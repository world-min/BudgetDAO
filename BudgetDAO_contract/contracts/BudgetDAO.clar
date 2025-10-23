;; title: BudgetDAO
;; version: 1.0.0
;; summary: Participatory budgeting framework for municipal allocation
;; description: A DAO contract that enables community members to propose projects,
;;              vote on proposals, and allocate municipal budgets democratically.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VOTED (err u102))
(define-constant ERR-VOTING-CLOSED (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u105))
(define-constant ERR-ALREADY-EXECUTED (err u106))
(define-constant ERR-INVALID-AMOUNT (err u107))
(define-constant ERR-VOTING-STILL-ACTIVE (err u108))

;; Voting parameters
(define-constant VOTING-PERIOD u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-constant APPROVAL-THRESHOLD u60) ;; 60% approval needed

;; data vars
;;
(define-data-var proposal-count uint u0)
(define-data-var total-budget uint u0)

;; data maps
;;
;; Proposals map
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 256),
    description: (string-ascii 1024),
    amount: uint,
    recipient: principal,
    votes-for: uint,
    votes-against: uint,
    start-block: uint,
    end-block: uint,
    executed: bool,
    approved: bool
  }
)

;; Track votes by voter and proposal
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool }
)

;; Track voting power (can be extended to token-based voting)
(define-map voting-power
  principal
  uint
)

;; public functions
;;

;; Initialize the DAO with a budget
(define-public (initialize-budget (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (ok (var-set total-budget amount))
  )
)

;; Register a voter with voting power
(define-public (register-voter (voter principal) (power uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set voting-power voter power))
  )
)

;; Create a new budget proposal
(define-public (create-proposal
    (title (string-ascii 256))
    (description (string-ascii 1024))
    (amount uint)
    (recipient principal))
  (let
    (
      (proposal-id (+ (var-get proposal-count) u1))
      (start-block stacks-block-height)
      (end-block (+ stacks-block-height VOTING-PERIOD))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= amount (var-get total-budget)) ERR-INSUFFICIENT-FUNDS)

    (map-set proposals proposal-id
      {
        proposer: tx-sender,
        title: title,
        description: description,
        amount: amount,
        recipient: recipient,
        votes-for: u0,
        votes-against: u0,
        start-block: start-block,
        end-block: end-block,
        executed: false,
        approved: false
      }
    )
    (var-set proposal-count proposal-id)
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (voter-power (default-to u1 (map-get? voting-power tx-sender)))
      (vote-key { proposal-id: proposal-id, voter: tx-sender })
    )
    ;; Check if voting is still active
    (asserts! (< stacks-block-height (get end-block proposal)) ERR-VOTING-CLOSED)

    ;; Check if voter has already voted
    (asserts! (is-none (map-get? votes vote-key)) ERR-ALREADY-VOTED)

    ;; Record the vote
    (map-set votes vote-key { vote: vote-for })

    ;; Update vote counts
    (if vote-for
      (map-set proposals proposal-id
        (merge proposal { votes-for: (+ (get votes-for proposal) voter-power) })
      )
      (map-set proposals proposal-id
        (merge proposal { votes-against: (+ (get votes-against proposal) voter-power) })
      )
    )
    (ok true)
  )
)

;; Finalize proposal after voting period
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (approval-rate (if (> total-votes u0)
                        (/ (* (get votes-for proposal) u100) total-votes)
                        u0))
    )
    ;; Check if voting period has ended
    (asserts! (>= stacks-block-height (get end-block proposal)) ERR-VOTING-STILL-ACTIVE)

    ;; Check if proposal is approved
    (let ((is-approved (>= approval-rate APPROVAL-THRESHOLD)))
      (map-set proposals proposal-id
        (merge proposal { approved: is-approved })
      )
      (ok is-approved)
    )
  )
)

;; Execute an approved proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
    ;; Check if proposal is approved
    (asserts! (get approved proposal) ERR-PROPOSAL-NOT-APPROVED)

    ;; Check if not already executed
    (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)

    ;; Check if sufficient budget remains
    (asserts! (>= (var-get total-budget) (get amount proposal)) ERR-INSUFFICIENT-FUNDS)

    ;; Mark as executed and deduct from budget
    (map-set proposals proposal-id
      (merge proposal { executed: true })
    )
    (var-set total-budget (- (var-get total-budget) (get amount proposal)))

    ;; Note: In a real implementation, you would transfer funds here
    ;; For now, we just track the allocation
    (ok true)
  )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
  (ok (var-get proposal-count))
)

;; Get remaining budget
(define-read-only (get-remaining-budget)
  (ok (var-get total-budget))
)

;; Check if a voter has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get voter's voting power
(define-read-only (get-voting-power (voter principal))
  (ok (default-to u1 (map-get? voting-power voter)))
)

;; Get vote details for a voter on a specific proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Check if proposal is currently active for voting
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok (and
                    (>= stacks-block-height (get start-block proposal))
                    (< stacks-block-height (get end-block proposal))
                    (not (get executed proposal))))
    (err ERR-PROPOSAL-NOT-FOUND)
  )
)

;; private functions
;;
