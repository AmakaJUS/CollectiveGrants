;; CollectiveGrants - Participatory Budgeting Protocol
;; A quadratic allocation system for transparent community funding decisions

;; Constants
(define-constant system-controller tx-sender)
(define-constant err-controller-only (err u100))
(define-constant err-does-not-exist (err u101))
(define-constant err-duplicate-entry (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-session-closed (err u104))
(define-constant err-session-expired (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-permission-denied (err u107))

;; Data Variables
(define-data-var session-counter uint u0)
(define-data-var system-fee-rate uint u200) ;; 2% (in basis points)

;; Data Maps
(define-map voting-sessions
  uint
  {
    session-title: (string-ascii 50),
    session-info: (string-ascii 500),
    organizer: principal,
    funding-pool: uint,
    votes-total: uint,
    opens-at: uint,
    closes-at: uint,
    votes-enabled: bool,
    session-complete: bool
  }
)

(define-map proposals
  { session-key: uint, proposal-key: uint }
  {
    author: principal,
    proposal-title: (string-ascii 50),
    proposal-info: (string-ascii 500),
    votes-received: uint,
    voter-count: uint,
    is-active: bool
  }
)

(define-map proposal-counter
  uint
  uint
)

(define-map votes
  { session-key: uint, proposal-key: uint, voter: principal }
  {
    vote-amount: uint,
    vote-block: uint
  }
)

(define-map proposal-voters
  { session-key: uint, proposal-key: uint }
  (list 1000 principal)
)

;; Read-only functions
(define-read-only (get-voting-session (session-key uint))
  (map-get? voting-sessions session-key)
)

(define-read-only (get-proposal (session-key uint) (proposal-key uint))
  (map-get? proposals { session-key: session-key, proposal-key: proposal-key })
)

(define-read-only (get-vote (session-key uint) (proposal-key uint) (voter principal))
  (map-get? votes { session-key: session-key, proposal-key: proposal-key, voter: voter })
)

(define-read-only (get-session-counter)
  (var-get session-counter)
)

(define-read-only (get-proposal-count (session-key uint))
  (default-to u0 (map-get? proposal-counter session-key))
)

;; Helper function for square root using lookup table approach
;; This calculates sqrt for common voter count values
(define-read-only (sqrt-approximation (n uint))
  (if (<= n u1)
    n
    (if (<= n u4)
      u2
      (if (<= n u9)
        u3
        (if (<= n u16)
          u4
          (if (<= n u25)
            u5
            (if (<= n u36)
              u6
              (if (<= n u49)
                u7
                (if (<= n u64)
                  u8
                  (if (<= n u81)
                    u9
                    (if (<= n u100)
                      u10
                      (if (<= n u144)
                        u12
                        (if (<= n u196)
                          u14
                          (if (<= n u256)
                            u16
                            (if (<= n u400)
                              u20
                              (if (<= n u625)
                                u25
                                (if (<= n u900)
                                  u30
                                  (if (<= n u1600)
                                    u40
                                    (if (<= n u2500)
                                      u50
                                      (if (<= n u10000)
                                        u100
                                        (if (<= n u40000)
                                          u200
                                          (if (<= n u90000)
                                            u300
                                            (if (<= n u160000)
                                              u400
                                              (if (<= n u1000000)
                                                u1000
                                                u1000
                                              )
                                            )
                                          )
                                        )
                                      )
                                    )
                                  )
                                )
                              )
                            )
                          )
                        )
                      )
                    )
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)

;; Calculate funding allocation for a proposal using quadratic formula
(define-read-only (calculate-funding-allocation (session-key uint) (proposal-key uint))
  (let
    (
      (session-details (unwrap! (get-voting-session session-key) u0))
      (proposal-details (unwrap! (get-proposal session-key proposal-key) u0))
      (available-funds (get funding-pool session-details))
      (num-voters (get voter-count proposal-details))
    )
    ;; Quadratic funding formula: sqrt(voter-count) * base-amount
    ;; In production, calculate sum of sqrt of individual votes
    (if (> num-voters u0)
      (* (sqrt-approximation num-voters) u1000000) ;; 1 STX per sqrt of voters
      u0
    )
  )
)

;; Public functions

;; Initialize a new voting session
(define-public (start-session 
  (session-title (string-ascii 50))
  (session-info (string-ascii 500))
  (duration-blocks uint))
  (let
    (
      (new-session-key (+ (var-get session-counter) u1))
      (opens-at stacks-block-height)
      (closes-at (+ stacks-block-height duration-blocks))
    )
    (map-set voting-sessions new-session-key {
      session-title: session-title,
      session-info: session-info,
      organizer: tx-sender,
      funding-pool: u0,
      votes-total: u0,
      opens-at: opens-at,
      closes-at: closes-at,
      votes-enabled: true,
      session-complete: false
    })
    (var-set session-counter new-session-key)
    (map-set proposal-counter new-session-key u0)
    (ok new-session-key)
  )
)

;; Contribute to funding pool
(define-public (add-to-pool (session-key uint) (amount uint))
  (let
    (
      (session-details (unwrap! (get-voting-session session-key) err-does-not-exist))
    )
    (asserts! (> amount u0) err-invalid-input)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set voting-sessions session-key
      (merge session-details { funding-pool: (+ (get funding-pool session-details) amount) })
    )
    (ok true)
  )
)

;; Submit a proposal to a voting session
(define-public (create-proposal
  (session-key uint)
  (proposal-title (string-ascii 50))
  (proposal-info (string-ascii 500)))
  (let
    (
      (session-details (unwrap! (get-voting-session session-key) err-does-not-exist))
      (current-count (get-proposal-count session-key))
      (new-proposal-key (+ current-count u1))
    )
    (asserts! (get votes-enabled session-details) err-session-closed)
    (asserts! (< stacks-block-height (get closes-at session-details)) err-session-expired)
    
    (map-set proposals 
      { session-key: session-key, proposal-key: new-proposal-key }
      {
        author: tx-sender,
        proposal-title: proposal-title,
        proposal-info: proposal-info,
        votes-received: u0,
        voter-count: u0,
        is-active: true
      }
    )
    (map-set proposal-counter session-key new-proposal-key)
    (ok new-proposal-key)
  )
)

;; Vote for a proposal
(define-public (cast-vote (session-key uint) (proposal-key uint) (amount uint))
  (let
    (
      (session-details (unwrap! (get-voting-session session-key) err-does-not-exist))
      (proposal-details (unwrap! (get-proposal session-key proposal-key) err-does-not-exist))
      (previous-vote (get-vote session-key proposal-key tx-sender))
    )
    (asserts! (get votes-enabled session-details) err-session-closed)
    (asserts! (>= stacks-block-height (get opens-at session-details)) err-session-closed)
    (asserts! (< stacks-block-height (get closes-at session-details)) err-session-expired)
    (asserts! (> amount u0) err-invalid-input)
    (asserts! (is-none previous-vote) err-already-voted)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record vote
    (map-set votes
      { session-key: session-key, proposal-key: proposal-key, voter: tx-sender }
      { vote-amount: amount, vote-block: stacks-block-height }
    )
    
    ;; Update proposal stats
    (map-set proposals
      { session-key: session-key, proposal-key: proposal-key }
      (merge proposal-details {
        votes-received: (+ (get votes-received proposal-details) amount),
        voter-count: (+ (get voter-count proposal-details) u1)
      })
    )
    
    ;; Update session stats
    (map-set voting-sessions session-key
      (merge session-details {
        votes-total: (+ (get votes-total session-details) amount)
      })
    )
    
    (ok true)
  )
)

;; Finalize voting session and enable fund claims
(define-public (end-session (session-key uint))
  (let
    (
      (session-details (unwrap! (get-voting-session session-key) err-does-not-exist))
    )
    (asserts! (is-eq tx-sender (get organizer session-details)) err-permission-denied)
    (asserts! (>= stacks-block-height (get closes-at session-details)) err-session-closed)
    (asserts! (not (get session-complete session-details)) err-duplicate-entry)
    
    (map-set voting-sessions session-key
      (merge session-details { session-complete: true, votes-enabled: false })
    )
    (ok true)
  )
)

;; Claim allocated funds (for proposal authors after session ends)
(define-public (collect-funds (session-key uint) (proposal-key uint))
  (let
    (
      (session-details (unwrap! (get-voting-session session-key) err-does-not-exist))
      (proposal-details (unwrap! (get-proposal session-key proposal-key) err-does-not-exist))
      (funding-match (calculate-funding-allocation session-key proposal-key))
      (total-funds (+ (get votes-received proposal-details) funding-match))
    )
    (asserts! (is-eq tx-sender (get author proposal-details)) err-permission-denied)
    (asserts! (get session-complete session-details) err-session-closed)
    
    ;; Transfer funds from contract to proposal author
    (try! (as-contract (stx-transfer? total-funds tx-sender (get author proposal-details))))
    
    ;; Mark proposal as finalized
    (map-set proposals
      { session-key: session-key, proposal-key: proposal-key }
      (merge proposal-details { is-active: false })
    )
    
    (ok total-funds)
  )
)

;; Admin function to modify system fee
(define-public (set-system-fee (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender system-controller) err-controller-only)
    (asserts! (<= new-rate u1000) err-invalid-input) ;; Max 10%
    (var-set system-fee-rate new-rate)
    (ok true)
  )
)