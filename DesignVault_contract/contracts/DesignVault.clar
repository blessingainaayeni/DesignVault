;; title: DesignVault
;; version: 1.0.0
;; summary: Peer-judged design competition with blind voting and tokenized prize escrow
;; description: A smart contract enabling creative submissions, blind voting phases,
;;              and merit-based winner selection with STX prize pool mechanics.

;; ==================== CONSTANTS ====================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-COMPETITION-NOT-FOUND (err u101))
(define-constant ERR-COMPETITION-NOT-ACTIVE (err u102))
(define-constant ERR-SUBMISSION-PERIOD-ENDED (err u103))
(define-constant ERR-VOTING-NOT-STARTED (err u104))
(define-constant ERR-VOTING-ENDED (err u105))
(define-constant ERR-ALREADY-SUBMITTED (err u106))
(define-constant ERR-ALREADY-VOTED (err u107))
(define-constant ERR-CANNOT-VOTE-OWN (err u108))
(define-constant ERR-INVALID-SUBMISSION (err u109))
(define-constant ERR-COMPETITION-NOT-ENDED (err u110))
(define-constant ERR-ALREADY-CLAIMED (err u111))
(define-constant ERR-NOT-WINNER (err u112))
(define-constant ERR-INSUFFICIENT-FUNDS (err u113))
(define-constant ERR-INVALID-PARAMETERS (err u114))
(define-constant ERR-NO-SUBMISSIONS (err u115))
(define-constant ERR-TRANSFER-FAILED (err u116))

;; Competition phases
(define-constant PHASE-SUBMISSION u1)
(define-constant PHASE-VOTING u2)
(define-constant PHASE-ENDED u3)

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; ==================== DATA VARIABLES ====================

;; Competition counter for unique IDs
(define-data-var competition-counter uint u0)

;; ==================== DATA MAPS ====================

;; Competition details
(define-map competitions
  uint ;; competition-id
  {
    organizer: principal,
    title: (string-utf8 100),
    description: (string-utf8 500),
    prize-pool: uint,
    submission-deadline: uint,
    voting-deadline: uint,
    winner: (optional principal),
    winner-claimed: bool,
    submission-count: uint,
    total-votes: uint,
    is-active: bool
  }
)

;; Submissions mapping
(define-map submissions
  { competition-id: uint, submitter: principal }
  {
    submission-hash: (buff 32),  ;; Hash of design for blind judging
    submission-uri: (string-utf8 256),  ;; URI to design (revealed after voting)
    vote-count: uint,
    submitted-at: uint
  }
)

;; Track submission order for iteration (submission index -> submitter)
(define-map submission-index
  { competition-id: uint, index: uint }
  principal
)

;; Voting records (to prevent double voting)
(define-map votes
  { competition-id: uint, voter: principal, submission-index: uint }
  bool
)

;; Track voter participation per competition
(define-map voter-participation
  { competition-id: uint, voter: principal }
  uint ;; number of votes cast
)

;; ==================== PRIVATE FUNCTIONS ====================

;; Get current block height
(define-private (get-current-block)
  stacks-block-height
)

;; Check if caller is competition organizer
(define-private (is-organizer (competition-id uint) (caller principal))
  (match (map-get? competitions competition-id)
    competition (is-eq (get organizer competition) caller)
    false
  )
)

;; Get competition phase based on deadlines
(define-private (get-competition-phase (competition-id uint))
  (match (map-get? competitions competition-id)
    competition
      (let ((current-block (get-current-block)))
        (if (<= current-block (get submission-deadline competition))
          PHASE-SUBMISSION
          (if (<= current-block (get voting-deadline competition))
            PHASE-VOTING
            PHASE-ENDED
          )
        )
      )
    u0 ;; Competition not found
  )
)

;; ==================== PUBLIC FUNCTIONS ====================

;; Create a new design competition
(define-public (create-competition
    (title (string-utf8 100))
    (description (string-utf8 500))
    (submission-duration uint)
    (voting-duration uint)
  )
  (let (
      (competition-id (+ (var-get competition-counter) u1))
      (current-block (get-current-block))
      (submission-deadline (+ current-block submission-duration))
      (voting-deadline (+ submission-deadline voting-duration))
      (prize-amount (stx-get-balance tx-sender))
    )
    ;; Validate parameters
    (asserts! (> submission-duration u0) ERR-INVALID-PARAMETERS)
    (asserts! (> voting-duration u0) ERR-INVALID-PARAMETERS)

    ;; Create competition entry
    (map-set competitions competition-id {
      organizer: tx-sender,
      title: title,
      description: description,
      prize-pool: u0,
      submission-deadline: submission-deadline,
      voting-deadline: voting-deadline,
      winner: none,
      winner-claimed: false,
      submission-count: u0,
      total-votes: u0,
      is-active: true
    })

    ;; Update counter
    (var-set competition-counter competition-id)

    (ok competition-id)
  )
)

;; Fund competition prize pool
(define-public (fund-competition (competition-id uint) (amount uint))
  (let (
      (competition (unwrap! (map-get? competitions competition-id) ERR-COMPETITION-NOT-FOUND))
    )
    ;; Check competition is still active
    (asserts! (get is-active competition) ERR-COMPETITION-NOT-ACTIVE)

    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Update prize pool
    (map-set competitions competition-id
      (merge competition { prize-pool: (+ (get prize-pool competition) amount) })
    )

    (ok amount)
  )
)

;; Submit a design entry
(define-public (submit-design
    (competition-id uint)
    (submission-hash (buff 32))
    (submission-uri (string-utf8 256))
  )
  (let (
      (competition (unwrap! (map-get? competitions competition-id) ERR-COMPETITION-NOT-FOUND))
      (current-phase (get-competition-phase competition-id))
      (current-submission-count (get submission-count competition))
    )
    ;; Validate submission period
    (asserts! (get is-active competition) ERR-COMPETITION-NOT-ACTIVE)
    (asserts! (is-eq current-phase PHASE-SUBMISSION) ERR-SUBMISSION-PERIOD-ENDED)

    ;; Check for duplicate submission
    (asserts! (is-none (map-get? submissions { competition-id: competition-id, submitter: tx-sender }))
              ERR-ALREADY-SUBMITTED)

    ;; Store submission
    (map-set submissions
      { competition-id: competition-id, submitter: tx-sender }
      {
        submission-hash: submission-hash,
        submission-uri: submission-uri,
        vote-count: u0,
        submitted-at: (get-current-block)
      }
    )

    ;; Store submission index for iteration
    (map-set submission-index
      { competition-id: competition-id, index: current-submission-count }
      tx-sender
    )

    ;; Update submission count
    (map-set competitions competition-id
      (merge competition { submission-count: (+ current-submission-count u1) })
    )

    (ok current-submission-count)
  )
)

;; Cast a vote for a submission (blind voting by index)
(define-public (vote (competition-id uint) (submission-idx uint))
  (let (
      (competition (unwrap! (map-get? competitions competition-id) ERR-COMPETITION-NOT-FOUND))
      (current-phase (get-competition-phase competition-id))
      (submitter (unwrap! (map-get? submission-index { competition-id: competition-id, index: submission-idx })
                          ERR-INVALID-SUBMISSION))
      (submission (unwrap! (map-get? submissions { competition-id: competition-id, submitter: submitter })
                           ERR-INVALID-SUBMISSION))
      (current-participation (default-to u0 (map-get? voter-participation
                              { competition-id: competition-id, voter: tx-sender })))
    )
    ;; Validate voting period
    (asserts! (get is-active competition) ERR-COMPETITION-NOT-ACTIVE)
    (asserts! (is-eq current-phase PHASE-VOTING) ERR-VOTING-NOT-STARTED)

    ;; Cannot vote for own submission
    (asserts! (not (is-eq submitter tx-sender)) ERR-CANNOT-VOTE-OWN)

    ;; Check if already voted for this submission
    (asserts! (is-none (map-get? votes { competition-id: competition-id, voter: tx-sender, submission-index: submission-idx }))
              ERR-ALREADY-VOTED)

    ;; Record vote
    (map-set votes
      { competition-id: competition-id, voter: tx-sender, submission-index: submission-idx }
      true
    )

    ;; Update voter participation
    (map-set voter-participation
      { competition-id: competition-id, voter: tx-sender }
      (+ current-participation u1)
    )

    ;; Update submission vote count
    (map-set submissions
      { competition-id: competition-id, submitter: submitter }
      (merge submission { vote-count: (+ (get vote-count submission) u1) })
    )

    ;; Update total votes in competition
    (map-set competitions competition-id
      (merge competition { total-votes: (+ (get total-votes competition) u1) })
    )

    (ok true)
  )
)

;; Finalize competition and determine winner (can be called by anyone after voting ends)
(define-public (finalize-competition (competition-id uint))
  (let (
      (competition (unwrap! (map-get? competitions competition-id) ERR-COMPETITION-NOT-FOUND))
      (current-phase (get-competition-phase competition-id))
    )
    ;; Must be after voting period
    (asserts! (is-eq current-phase PHASE-ENDED) ERR-COMPETITION-NOT-ENDED)
    (asserts! (get is-active competition) ERR-COMPETITION-NOT-ACTIVE)
    (asserts! (> (get submission-count competition) u0) ERR-NO-SUBMISSIONS)

    ;; Find winner (submission with most votes)
    (let (
        (winner-data (find-winner competition-id (get submission-count competition)))
      )
      ;; Update competition with winner
      (map-set competitions competition-id
        (merge competition {
          winner: (some (get winner winner-data)),
          is-active: false
        })
      )

      (ok (get winner winner-data))
    )
  )
)

;; Helper to find winner by iterating through submissions
(define-private (find-winner (competition-id uint) (submission-count uint))
  (fold check-highest-votes
    (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19)
    { competition-id: competition-id, max-count: submission-count, winner: CONTRACT-OWNER, highest-votes: u0 }
  )
)

(define-private (check-highest-votes
    (index uint)
    (acc { competition-id: uint, max-count: uint, winner: principal, highest-votes: uint })
  )
  (if (>= index (get max-count acc))
    acc
    (match (map-get? submission-index { competition-id: (get competition-id acc), index: index })
      submitter
        (match (map-get? submissions { competition-id: (get competition-id acc), submitter: submitter })
          submission
            (if (> (get vote-count submission) (get highest-votes acc))
              (merge acc { winner: submitter, highest-votes: (get vote-count submission) })
              acc
            )
          acc
        )
      acc
    )
  )
)

;; Winner claims prize
(define-public (claim-prize (competition-id uint))
  (let (
      (competition (unwrap! (map-get? competitions competition-id) ERR-COMPETITION-NOT-FOUND))
      (winner (unwrap! (get winner competition) ERR-COMPETITION-NOT-ENDED))
    )
    ;; Verify caller is winner
    (asserts! (is-eq winner tx-sender) ERR-NOT-WINNER)
    (asserts! (not (get winner-claimed competition)) ERR-ALREADY-CLAIMED)

    ;; Transfer prize
    (try! (as-contract (stx-transfer? (get prize-pool competition) tx-sender winner)))

    ;; Mark as claimed
    (map-set competitions competition-id
      (merge competition { winner-claimed: true })
    )

    (ok (get prize-pool competition))
  )
)

;; Cancel competition (only organizer, only before any submissions)
(define-public (cancel-competition (competition-id uint))
  (let (
      (competition (unwrap! (map-get? competitions competition-id) ERR-COMPETITION-NOT-FOUND))
    )
    ;; Only organizer can cancel
    (asserts! (is-organizer competition-id tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active competition) ERR-COMPETITION-NOT-ACTIVE)
    (asserts! (is-eq (get submission-count competition) u0) ERR-NOT-AUTHORIZED)

    ;; Refund prize pool if any
    (if (> (get prize-pool competition) u0)
      (try! (as-contract (stx-transfer? (get prize-pool competition) tx-sender (get organizer competition))))
      true
    )

    ;; Mark as inactive
    (map-set competitions competition-id
      (merge competition { is-active: false })
    )

    (ok true)
  )
)

;; ==================== READ-ONLY FUNCTIONS ====================

;; Get competition details
(define-read-only (get-competition (competition-id uint))
  (map-get? competitions competition-id)
)

;; Get current phase of competition
(define-read-only (get-phase (competition-id uint))
  (get-competition-phase competition-id)
)

;; Get submission by submitter
(define-read-only (get-submission (competition-id uint) (submitter principal))
  (map-get? submissions { competition-id: competition-id, submitter: submitter })
)

;; Get submission by index
(define-read-only (get-submission-by-index (competition-id uint) (index uint))
  (match (map-get? submission-index { competition-id: competition-id, index: index })
    submitter (map-get? submissions { competition-id: competition-id, submitter: submitter })
    none
  )
)

;; Check if user has voted for a specific submission
(define-read-only (has-voted (competition-id uint) (voter principal) (submission-idx uint))
  (is-some (map-get? votes { competition-id: competition-id, voter: voter, submission-index: submission-idx }))
)

;; Get voter's total votes in a competition
(define-read-only (get-voter-participation (competition-id uint) (voter principal))
  (default-to u0 (map-get? voter-participation { competition-id: competition-id, voter: voter }))
)

;; Get total competitions created
(define-read-only (get-total-competitions)
  (var-get competition-counter)
)

;; Get submitter address by index (for revealing after voting)
(define-read-only (get-submitter-by-index (competition-id uint) (index uint))
  (map-get? submission-index { competition-id: competition-id, index: index })
)

;; Check if address has submitted to competition
(define-read-only (has-submitted (competition-id uint) (submitter principal))
  (is-some (map-get? submissions { competition-id: competition-id, submitter: submitter }))
)

;; Get competition winner
(define-read-only (get-winner (competition-id uint))
  (match (map-get? competitions competition-id)
    competition (get winner competition)
    none
  )
)
