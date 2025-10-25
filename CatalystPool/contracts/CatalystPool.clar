;; CatalystPool - Quadratic Funding for Public Good Projects
;; A community-driven funding mechanism that amplifies grassroots support on Stacks

;; Constants
(define-constant protocol-admin tx-sender)
(define-constant err-admin-required (err u100))
(define-constant err-resource-missing (err u101))
(define-constant err-resource-exists (err u102))
(define-constant err-amount-invalid (err u103))
(define-constant err-campaign-closed (err u104))
(define-constant err-campaign-expired (err u105))
(define-constant err-pledge-exists (err u106))
(define-constant err-access-denied (err u107))

;; Data Variables
(define-data-var campaign-index uint u0)
(define-data-var protocol-fee-bps uint u200) ;; 2% (in basis points)

;; Data Maps
(define-map campaigns
  uint
  {
    campaign-name: (string-ascii 50),
    campaign-details: (string-ascii 500),
    organizer: principal,
    multiplier-fund: uint,
    pledge-total: uint,
    launch-block: uint,
    deadline-block: uint,
    accepting-pledges: bool,
    settled: bool
  }
)

(define-map initiatives
  { campaign-id: uint, initiative-id: uint }
  {
    founder: principal,
    initiative-name: (string-ascii 50),
    initiative-details: (string-ascii 500),
    pledges-collected: uint,
    supporter-total: uint,
    active: bool
  }
)

(define-map initiative-index
  uint
  uint
)

(define-map pledge-ledger
  { campaign-id: uint, initiative-id: uint, supporter: principal }
  {
    pledge-amount: uint,
    pledge-block: uint
  }
)

(define-map initiative-supporters
  { campaign-id: uint, initiative-id: uint }
  (list 1000 principal)
)

;; Read-only functions
(define-read-only (get-campaign (campaign-id uint))
  (map-get? campaigns campaign-id)
)

(define-read-only (get-initiative (campaign-id uint) (initiative-id uint))
  (map-get? initiatives { campaign-id: campaign-id, initiative-id: initiative-id })
)

(define-read-only (get-pledge (campaign-id uint) (initiative-id uint) (supporter principal))
  (map-get? pledge-ledger { campaign-id: campaign-id, initiative-id: initiative-id, supporter: supporter })
)

(define-read-only (get-campaign-index)
  (var-get campaign-index)
)

(define-read-only (get-initiative-count (campaign-id uint))
  (default-to u0 (map-get? initiative-index campaign-id))
)

;; Helper function for square root using lookup table approach
;; This calculates sqrt for common supporter count values
(define-read-only (compute-sqrt (n uint))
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

;; Calculate multiplier bonus for an initiative using quadratic formula
(define-read-only (compute-multiplier-bonus (campaign-id uint) (initiative-id uint))
  (let
    (
      (campaign-info (unwrap! (get-campaign campaign-id) u0))
      (initiative-info (unwrap! (get-initiative campaign-id initiative-id) u0))
      (fund-balance (get multiplier-fund campaign-info))
      (supporter-count (get supporter-total initiative-info))
    )
    ;; Quadratic funding formula: sqrt(supporter-count) * base-amount
    ;; In production, calculate sum of sqrt of individual pledges
    (if (> supporter-count u0)
      (* (compute-sqrt supporter-count) u1000000) ;; 1 STX per sqrt of supporters
      u0
    )
  )
)

;; Public functions

;; Initialize a new funding campaign
(define-public (launch-campaign 
  (campaign-name (string-ascii 50))
  (campaign-details (string-ascii 500))
  (duration-blocks uint))
  (let
    (
      (new-campaign-id (+ (var-get campaign-index) u1))
      (launch-block stacks-block-height)
      (deadline-block (+ stacks-block-height duration-blocks))
    )
    (map-set campaigns new-campaign-id {
      campaign-name: campaign-name,
      campaign-details: campaign-details,
      organizer: tx-sender,
      multiplier-fund: u0,
      pledge-total: u0,
      launch-block: launch-block,
      deadline-block: deadline-block,
      accepting-pledges: true,
      settled: false
    })
    (var-set campaign-index new-campaign-id)
    (map-set initiative-index new-campaign-id u0)
    (ok new-campaign-id)
  )
)

;; Contribute to multiplier fund
(define-public (deposit-multiplier (campaign-id uint) (amount uint))
  (let
    (
      (campaign-info (unwrap! (get-campaign campaign-id) err-resource-missing))
    )
    (asserts! (> amount u0) err-amount-invalid)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set campaigns campaign-id
      (merge campaign-info { multiplier-fund: (+ (get multiplier-fund campaign-info) amount) })
    )
    (ok true)
  )
)

;; Submit an initiative to a funding campaign
(define-public (register-initiative
  (campaign-id uint)
  (initiative-name (string-ascii 50))
  (initiative-details (string-ascii 500)))
  (let
    (
      (campaign-info (unwrap! (get-campaign campaign-id) err-resource-missing))
      (current-initiative-count (get-initiative-count campaign-id))
      (new-initiative-id (+ current-initiative-count u1))
    )
    (asserts! (get accepting-pledges campaign-info) err-campaign-closed)
    (asserts! (< stacks-block-height (get deadline-block campaign-info)) err-campaign-expired)
    
    (map-set initiatives 
      { campaign-id: campaign-id, initiative-id: new-initiative-id }
      {
        founder: tx-sender,
        initiative-name: initiative-name,
        initiative-details: initiative-details,
        pledges-collected: u0,
        supporter-total: u0,
        active: true
      }
    )
    (map-set initiative-index campaign-id new-initiative-id)
    (ok new-initiative-id)
  )
)

;; Make pledge to an initiative
(define-public (pledge-support (campaign-id uint) (initiative-id uint) (amount uint))
  (let
    (
      (campaign-info (unwrap! (get-campaign campaign-id) err-resource-missing))
      (initiative-info (unwrap! (get-initiative campaign-id initiative-id) err-resource-missing))
      (prior-pledge (get-pledge campaign-id initiative-id tx-sender))
    )
    (asserts! (get accepting-pledges campaign-info) err-campaign-closed)
    (asserts! (>= stacks-block-height (get launch-block campaign-info)) err-campaign-closed)
    (asserts! (< stacks-block-height (get deadline-block campaign-info)) err-campaign-expired)
    (asserts! (> amount u0) err-amount-invalid)
    (asserts! (is-none prior-pledge) err-pledge-exists)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record pledge
    (map-set pledge-ledger
      { campaign-id: campaign-id, initiative-id: initiative-id, supporter: tx-sender }
      { pledge-amount: amount, pledge-block: stacks-block-height }
    )
    
    ;; Update initiative stats
    (map-set initiatives
      { campaign-id: campaign-id, initiative-id: initiative-id }
      (merge initiative-info {
        pledges-collected: (+ (get pledges-collected initiative-info) amount),
        supporter-total: (+ (get supporter-total initiative-info) u1)
      })
    )
    
    ;; Update campaign stats
    (map-set campaigns campaign-id
      (merge campaign-info {
        pledge-total: (+ (get pledge-total campaign-info) amount)
      })
    )
    
    (ok true)
  )
)

;; Finalize funding campaign and enable withdrawals
(define-public (settle-campaign (campaign-id uint))
  (let
    (
      (campaign-info (unwrap! (get-campaign campaign-id) err-resource-missing))
    )
    (asserts! (is-eq tx-sender (get organizer campaign-info)) err-access-denied)
    (asserts! (>= stacks-block-height (get deadline-block campaign-info)) err-campaign-closed)
    (asserts! (not (get settled campaign-info)) err-resource-exists)
    
    (map-set campaigns campaign-id
      (merge campaign-info { settled: true, accepting-pledges: false })
    )
    (ok true)
  )
)

;; Claim funds (for founders after campaign settles)
(define-public (withdraw-funds (campaign-id uint) (initiative-id uint))
  (let
    (
      (campaign-info (unwrap! (get-campaign campaign-id) err-resource-missing))
      (initiative-info (unwrap! (get-initiative campaign-id initiative-id) err-resource-missing))
      (multiplier-bonus (compute-multiplier-bonus campaign-id initiative-id))
      (total-disbursement (+ (get pledges-collected initiative-info) multiplier-bonus))
    )
    (asserts! (is-eq tx-sender (get founder initiative-info)) err-access-denied)
    (asserts! (get settled campaign-info) err-campaign-closed)
    
    ;; Transfer funds from contract to founder
    (try! (as-contract (stx-transfer? total-disbursement tx-sender (get founder initiative-info))))
    
    ;; Mark initiative as finalized
    (map-set initiatives
      { campaign-id: campaign-id, initiative-id: initiative-id }
      (merge initiative-info { active: false })
    )
    
    (ok total-disbursement)
  )
)

;; Admin function to modify protocol fee
(define-public (adjust-protocol-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender protocol-admin) err-admin-required)
    (asserts! (<= new-fee u1000) err-amount-invalid) ;; Max 10%
    (var-set protocol-fee-bps new-fee)
    (ok true)
  )
)