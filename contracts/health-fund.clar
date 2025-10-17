;; Health Fund Contract for HealthDAO
;; Community-driven healthcare funding and governance system

;; Constants
(define-constant CONTRACT_ADMIN tx-sender)
(define-constant ERR_ADMIN_ONLY (err u400))
(define-constant ERR_INSUFFICIENT_FUNDS (err u401))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u402))
(define-constant ERR_PROPOSAL_EXPIRED (err u403))
(define-constant ERR_PROPOSAL_NOT_ACTIVE (err u404))
(define-constant ERR_ALREADY_VOTED (err u405))
(define-constant ERR_NOT_CONTRIBUTOR (err u406))
(define-constant ERR_CLINIC_NOT_VERIFIED (err u407))
(define-constant ERR_INVALID_AMOUNT (err u408))
(define-constant ERR_UNAUTHORIZED (err u409))
(define-constant ERR_PROPOSAL_NOT_APPROVED (err u410))
(define-constant ERR_EMERGENCY_ONLY (err u411))

;; Fund parameters
(define-constant MIN_CONTRIBUTION u1000000) ;; 1 STX minimum
(define-constant VOTING_PERIOD u100800) ;; 7 days in blocks
(define-constant APPROVAL_THRESHOLD u51) ;; 51% approval required
(define-constant EMERGENCY_RESERVE_PERCENT u10) ;; 10% reserve
(define-constant MAX_SINGLE_REQUEST_PERCENT u10) ;; 10% of fund max per request
(define-constant QUORUM_THRESHOLD u30) ;; 30% of contributors must vote

;; Proposal status constants
(define-constant STATUS_ACTIVE "active")
(define-constant STATUS_APPROVED "approved")
(define-constant STATUS_REJECTED "rejected")
(define-constant STATUS_EXECUTED "executed")
(define-constant STATUS_EXPIRED "expired")

;; Data Variables
(define-data-var total-fund-balance uint u0)
(define-data-var total-contributors uint u0)
(define-data-var next-proposal-id uint u1)
(define-data-var total-proposals uint u0)
(define-data-var emergency-reserve uint u0)
(define-data-var total-distributed uint u0)

;; Contributor data
(define-map contributors
  { contributor: principal }
  {
    total-contributed: uint,
    first-contribution-block: uint,
    last-contribution-block: uint,
    voting-power: uint,
    votes-cast: uint
  }
)

;; Funding proposals
(define-map proposals
  { proposal-id: uint }
  {
    clinic-id: uint,
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    requested-amount: uint,
    submission-block: uint,
    voting-deadline: uint,
    status: (string-ascii 20),
    yes-votes: uint,
    no-votes: uint,
    total-voting-power: uint,
    executed-at-block: (optional uint)
  }
)

;; Voting records
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote: bool,
    voting-power: uint,
    voted-at-block: uint
  }
)

;; Outcome reports
(define-map outcomes
  { proposal-id: uint }
  {
    reporter: principal,
    outcome-description: (string-ascii 500),
    impact-metrics: (string-ascii 300),
    reported-at-block: uint,
    funds-utilized: uint
  }
)

;; Emergency fund usage tracking
(define-map emergency-withdrawals
  { withdrawal-id: uint }
  {
    admin: principal,
    amount: uint,
    reason: (string-ascii 300),
    withdrawn-at-block: uint
  }
)

(define-data-var next-withdrawal-id uint u1)

;; Contribute to the health fund
(define-public (contribute-to-fund (amount uint))
  (begin
    ;; Validate contribution amount
    (asserts! (>= amount MIN_CONTRIBUTION) ERR_INVALID_AMOUNT)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update contributor record
    (let
      (
        (current-contributor (default-to 
          {
            total-contributed: u0,
            first-contribution-block: stacks-block-height,
            last-contribution-block: stacks-block-height,
            voting-power: u0,
            votes-cast: u0
          }
          (map-get? contributors { contributor: tx-sender })
        ))
        (new-total (+ (get total-contributed current-contributor) amount))
        (new-voting-power (/ new-total MIN_CONTRIBUTION)) ;; 1 voting power per minimum contribution
      )
      
      ;; Update contributor data
      (map-set contributors
        { contributor: tx-sender }
        (merge current-contributor {
          total-contributed: new-total,
          last-contribution-block: stacks-block-height,
          voting-power: new-voting-power
        })
      )
      
      ;; If first-time contributor, increment count
      (if (is-eq (get total-contributed current-contributor) u0)
        (var-set total-contributors (+ (var-get total-contributors) u1))
        true
      )
      
      ;; Update fund balance and emergency reserve
      (var-set total-fund-balance (+ (var-get total-fund-balance) amount))
      (var-set emergency-reserve (/ (* (var-get total-fund-balance) EMERGENCY_RESERVE_PERCENT) u100))
      
      (print { event: "contribution", contributor: tx-sender, amount: amount })
      (ok true)
    )
  )
)

;; Request funding (verified clinics only)
(define-public (request-funding (clinic-id uint) (title (string-ascii 100)) (description (string-ascii 500)) (amount uint))
  (let
    (
      (proposal-id (var-get next-proposal-id))
      (max-request (/ (* (var-get total-fund-balance) MAX_SINGLE_REQUEST_PERCENT) u100))
      (available-funds (- (var-get total-fund-balance) (var-get emergency-reserve)))
    )
    ;; Validate amount
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= amount max-request) ERR_INVALID_AMOUNT)
    (asserts! (<= amount available-funds) ERR_INSUFFICIENT_FUNDS)
    
    ;; For simplicity, we'll skip the clinic verification check in this demo
    ;; In a real implementation, we'd check the clinic registry contract
    
    ;; Create proposal
    (map-set proposals
      { proposal-id: proposal-id }
      {
        clinic-id: clinic-id,
        proposer: tx-sender,
        title: title,
        description: description,
        requested-amount: amount,
        submission-block: stacks-block-height,
        voting-deadline: (+ stacks-block-height VOTING_PERIOD),
        status: STATUS_ACTIVE,
        yes-votes: u0,
        no-votes: u0,
        total-voting-power: u0,
        executed-at-block: none
      }
    )
    
    ;; Update counters
    (var-set next-proposal-id (+ proposal-id u1))
    (var-set total-proposals (+ (var-get total-proposals) u1))
    
    (print { event: "funding-requested", proposal-id: proposal-id, clinic-id: clinic-id, amount: amount })
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
      (contributor (unwrap! (map-get? contributors { contributor: tx-sender }) ERR_NOT_CONTRIBUTOR))
      (voting-power (get voting-power contributor))
    )
    ;; Check if proposal is active
    (asserts! (is-eq (get status proposal) STATUS_ACTIVE) ERR_PROPOSAL_NOT_ACTIVE)
    
    ;; Check if voting period is still open
    (asserts! (<= stacks-block-height (get voting-deadline proposal)) ERR_PROPOSAL_EXPIRED)
    
    ;; Check if already voted
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR_ALREADY_VOTED)
    
    ;; Record vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      {
        vote: vote,
        voting-power: voting-power,
        voted-at-block: stacks-block-height
      }
    )
    
    ;; Update proposal vote counts
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        yes-votes: (if vote (+ (get yes-votes proposal) voting-power) (get yes-votes proposal)),
        no-votes: (if vote (get no-votes proposal) (+ (get no-votes proposal) voting-power)),
        total-voting-power: (+ (get total-voting-power proposal) voting-power)
      })
    )
    
    ;; Update contributor vote count
    (map-set contributors
      { contributor: tx-sender }
      (merge contributor { votes-cast: (+ (get votes-cast contributor) u1) })
    )
    
    (print { event: "vote-cast", proposal-id: proposal-id, voter: tx-sender, vote: vote })
    (ok true)
  )
)

;; Execute approved proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
      (total-votes (get total-voting-power proposal))
      (yes-votes (get yes-votes proposal))
      (approval-percentage (if (> total-votes u0) (/ (* yes-votes u100) total-votes) u0))
      (required-quorum (/ (* (var-get total-contributors) QUORUM_THRESHOLD) u100))
      (participating-contributors (+ 
        (/ (get yes-votes proposal) MIN_CONTRIBUTION)
        (/ (get no-votes proposal) MIN_CONTRIBUTION)
      ))
    )
    ;; Check if voting period has ended
    (asserts! (> stacks-block-height (get voting-deadline proposal)) ERR_PROPOSAL_NOT_ACTIVE)
    
    ;; Check if proposal is still active
    (asserts! (is-eq (get status proposal) STATUS_ACTIVE) ERR_PROPOSAL_NOT_ACTIVE)
    
    ;; Check quorum and approval
    (if (and 
          (>= participating-contributors required-quorum)
          (>= approval-percentage APPROVAL_THRESHOLD)
        )
      ;; Proposal approved - execute funding
      (begin
        ;; Transfer funds to proposal owner (clinic)
        (try! (as-contract (stx-transfer? (get requested-amount proposal) tx-sender (get proposer proposal))))
        
        ;; Update proposal status
        (map-set proposals
          { proposal-id: proposal-id }
          (merge proposal {
            status: STATUS_EXECUTED,
            executed-at-block: (some stacks-block-height)
          })
        )
        
        ;; Update fund tracking
        (var-set total-fund-balance (- (var-get total-fund-balance) (get requested-amount proposal)))
        (var-set total-distributed (+ (var-get total-distributed) (get requested-amount proposal)))
        (var-set emergency-reserve (/ (* (var-get total-fund-balance) EMERGENCY_RESERVE_PERCENT) u100))
        
        (print { event: "proposal-executed", proposal-id: proposal-id, amount: (get requested-amount proposal) })
        (ok true)
      )
      ;; Proposal rejected
      (begin
        (map-set proposals
          { proposal-id: proposal-id }
          (merge proposal { status: STATUS_REJECTED })
        )
        (print { event: "proposal-rejected", proposal-id: proposal-id })
        (ok false)
      )
    )
  )
)

;; Report outcome of funded program
(define-public (report-outcome 
  (proposal-id uint) 
  (outcome-description (string-ascii 500))
  (impact-metrics (string-ascii 300))
  (funds-utilized uint)
)
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_PROPOSAL_NOT_FOUND))
    )
    ;; Check if caller is the proposal owner
    (asserts! (is-eq (get proposer proposal) tx-sender) ERR_UNAUTHORIZED)
    
    ;; Check if proposal was executed
    (asserts! (is-eq (get status proposal) STATUS_EXECUTED) ERR_PROPOSAL_NOT_APPROVED)
    
    ;; Record outcome
    (map-set outcomes
      { proposal-id: proposal-id }
      {
        reporter: tx-sender,
        outcome-description: outcome-description,
        impact-metrics: impact-metrics,
        reported-at-block: stacks-block-height,
        funds-utilized: funds-utilized
      }
    )
    
    (print { event: "outcome-reported", proposal-id: proposal-id, reporter: tx-sender })
    (ok true)
  )
)

;; Emergency withdrawal (admin only)
(define-public (emergency-withdraw (amount uint) (reason (string-ascii 300)))
  (let
    (
      (withdrawal-id (var-get next-withdrawal-id))
      (available-emergency (var-get emergency-reserve))
    )
    ;; Check admin privileges
    (asserts! (is-eq tx-sender CONTRACT_ADMIN) ERR_ADMIN_ONLY)
    
    ;; Check amount doesn't exceed emergency reserve
    (asserts! (<= amount available-emergency) ERR_INSUFFICIENT_FUNDS)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    
    ;; Transfer emergency funds
    (try! (as-contract (stx-transfer? amount tx-sender CONTRACT_ADMIN)))
    
    ;; Record withdrawal
    (map-set emergency-withdrawals
      { withdrawal-id: withdrawal-id }
      {
        admin: tx-sender,
        amount: amount,
        reason: reason,
        withdrawn-at-block: stacks-block-height
      }
    )
    
    ;; Update balances
    (var-set total-fund-balance (- (var-get total-fund-balance) amount))
    (var-set emergency-reserve (- (var-get emergency-reserve) amount))
    (var-set next-withdrawal-id (+ withdrawal-id u1))
    
    (print { event: "emergency-withdrawal", amount: amount, reason: reason })
    (ok true)
  )
)

;; Read-only functions

;; Get fund balance
(define-read-only (get-fund-balance)
  (var-get total-fund-balance)
)

;; Get emergency reserve
(define-read-only (get-emergency-reserve)
  (var-get emergency-reserve)
)

;; Get available funds for allocation
(define-read-only (get-available-funds)
  (- (var-get total-fund-balance) (var-get emergency-reserve))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get contributor details
(define-read-only (get-contributor (contributor principal))
  (map-get? contributors { contributor: contributor })
)

;; Get vote record
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get outcome report
(define-read-only (get-outcome (proposal-id uint))
  (map-get? outcomes { proposal-id: proposal-id })
)

;; Get voting results for a proposal
(define-read-only (get-voting-results (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
    (let
      (
        (total-votes (get total-voting-power proposal))
        (yes-votes (get yes-votes proposal))
        (approval-percentage (if (> total-votes u0) (/ (* yes-votes u100) total-votes) u0))
      )
      (ok {
        yes-votes: yes-votes,
        no-votes: (get no-votes proposal),
        total-voting-power: total-votes,
        approval-percentage: approval-percentage,
        status: (get status proposal),
        voting-deadline: (get voting-deadline proposal)
      })
    )
    (err ERR_PROPOSAL_NOT_FOUND)
  )
)

;; Get total contributors
(define-read-only (get-total-contributors)
  (var-get total-contributors)
)

;; Get total proposals
(define-read-only (get-total-proposals)
  (var-get total-proposals)
)

;; Get total distributed funds
(define-read-only (get-total-distributed)
  (var-get total-distributed)
)

;; Get fund statistics
(define-read-only (get-fund-stats)
  {
    total-balance: (var-get total-fund-balance),
    emergency-reserve: (var-get emergency-reserve),
    available-funds: (- (var-get total-fund-balance) (var-get emergency-reserve)),
    total-contributors: (var-get total-contributors),
    total-proposals: (var-get total-proposals),
    total-distributed: (var-get total-distributed)
  }
)

;; Get contract admin
(define-read-only (get-contract-admin)
  CONTRACT_ADMIN
)

;; Check if proposal is active and accepting votes
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
    (and
      (is-eq (get status proposal) STATUS_ACTIVE)
      (<= stacks-block-height (get voting-deadline proposal))
    )
    false
  )
)
