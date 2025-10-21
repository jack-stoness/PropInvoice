;; title: PropInvoice
;; version: 1.0.0
;; summary: Real estate transaction invoicing protocol with earnest money tracking and closing cost calculations
;; description: This contract manages real estate transactions including earnest money deposits,
;; closing costs, and invoice generation for property transactions.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-transaction-closed (err u106))
(define-constant err-transaction-not-closed (err u107))
(define-constant err-invalid-status (err u108))

;; data vars
(define-data-var transaction-nonce uint u0)

;; Transaction status constants
(define-constant status-pending u1)
(define-constant status-earnest-deposited u2)
(define-constant status-closed u3)
(define-constant status-cancelled u4)

;; data maps
(define-map transactions
  { transaction-id: uint }
  {
    property-address: (string-ascii 256),
    buyer: principal,
    seller: principal,
    purchase-price: uint,
    earnest-money-deposited: uint,
    earnest-money-required: uint,
    status: uint,
    created-at: uint,
    closed-at: (optional uint)
  }
)

(define-map closing-costs
  { transaction-id: uint }
  {
    title-insurance: uint,
    appraisal-fee: uint,
    inspection-fee: uint,
    attorney-fee: uint,
    recording-fee: uint,
    transfer-tax: uint,
    other-fees: uint
  }
)

(define-map earnest-money-balance
  { transaction-id: uint }
  { balance: uint }
)

(define-map transaction-participants
  { transaction-id: uint, participant: principal }
  { is-authorized: bool }
)

;; private functions
(define-private (is-transaction-participant (transaction-id uint) (participant principal))
  (default-to false
    (get is-authorized
      (map-get? transaction-participants { transaction-id: transaction-id, participant: participant })
    )
  )
)

(define-private (calculate-total-closing-costs (transaction-id uint))
  (match (map-get? closing-costs { transaction-id: transaction-id })
    costs
    (ok (+
      (get title-insurance costs)
      (get appraisal-fee costs)
      (get inspection-fee costs)
      (get attorney-fee costs)
      (get recording-fee costs)
      (get transfer-tax costs)
      (get other-fees costs)
    ))
    (err err-not-found)
  )
)

;; public functions

;; Create a new real estate transaction
(define-public (create-transaction
  (property-address (string-ascii 256))
  (buyer principal)
  (seller principal)
  (purchase-price uint)
  (earnest-money-required uint)
)
  (let
    (
      (transaction-id (var-get transaction-nonce))
    )
    (asserts! (> purchase-price u0) err-invalid-amount)
    (asserts! (> earnest-money-required u0) err-invalid-amount)
    (asserts! (<= earnest-money-required purchase-price) err-invalid-amount)

    ;; Create transaction record
    (map-set transactions
      { transaction-id: transaction-id }
      {
        property-address: property-address,
        buyer: buyer,
        seller: seller,
        purchase-price: purchase-price,
        earnest-money-deposited: u0,
        earnest-money-required: earnest-money-required,
        status: status-pending,
        created-at: stacks-block-height,
        closed-at: none
      }
    )

    ;; Initialize earnest money balance
    (map-set earnest-money-balance
      { transaction-id: transaction-id }
      { balance: u0 }
    )

    ;; Initialize closing costs to zero
    (map-set closing-costs
      { transaction-id: transaction-id }
      {
        title-insurance: u0,
        appraisal-fee: u0,
        inspection-fee: u0,
        attorney-fee: u0,
        recording-fee: u0,
        transfer-tax: u0,
        other-fees: u0
      }
    )

    ;; Authorize buyer and seller
    (map-set transaction-participants
      { transaction-id: transaction-id, participant: buyer }
      { is-authorized: true }
    )
    (map-set transaction-participants
      { transaction-id: transaction-id, participant: seller }
      { is-authorized: true }
    )
    (map-set transaction-participants
      { transaction-id: transaction-id, participant: tx-sender }
      { is-authorized: true }
    )

    ;; Increment nonce
    (var-set transaction-nonce (+ transaction-id u1))

    (ok transaction-id)
  )
)

;; Deposit earnest money
(define-public (deposit-earnest-money (transaction-id uint) (amount uint))
  (let
    (
      (transaction (unwrap! (map-get? transactions { transaction-id: transaction-id }) err-not-found))
      (current-balance (unwrap! (map-get? earnest-money-balance { transaction-id: transaction-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get buyer transaction)) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (or (is-eq (get status transaction) status-pending)
                  (is-eq (get status transaction) status-earnest-deposited))
              err-transaction-closed)

    (let
      (
        (new-balance (+ (get balance current-balance) amount))
      )
      ;; Transfer STX from buyer to contract
      (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

      ;; Update balance
      (map-set earnest-money-balance
        { transaction-id: transaction-id }
        { balance: new-balance }
      )

      ;; Update transaction
      (map-set transactions
        { transaction-id: transaction-id }
        (merge transaction {
          earnest-money-deposited: new-balance,
          status: (if (>= new-balance (get earnest-money-required transaction))
                    status-earnest-deposited
                    status-pending)
        })
      )

      (ok new-balance)
    )
  )
)

;; Set closing costs (only authorized participants)
(define-public (set-closing-costs
  (transaction-id uint)
  (title-insurance uint)
  (appraisal-fee uint)
  (inspection-fee uint)
  (attorney-fee uint)
  (recording-fee uint)
  (transfer-tax uint)
  (other-fees uint)
)
  (let
    (
      (transaction (unwrap! (map-get? transactions { transaction-id: transaction-id }) err-not-found))
    )
    (asserts! (is-transaction-participant transaction-id tx-sender) err-unauthorized)
    (asserts! (not (is-eq (get status transaction) status-closed)) err-transaction-closed)

    (map-set closing-costs
      { transaction-id: transaction-id }
      {
        title-insurance: title-insurance,
        appraisal-fee: appraisal-fee,
        inspection-fee: inspection-fee,
        attorney-fee: attorney-fee,
        recording-fee: recording-fee,
        transfer-tax: transfer-tax,
        other-fees: other-fees
      }
    )

    (ok true)
  )
)

;; Close transaction
(define-public (close-transaction (transaction-id uint))
  (let
    (
      (transaction (unwrap! (map-get? transactions { transaction-id: transaction-id }) err-not-found))
      (earnest-balance (unwrap! (map-get? earnest-money-balance { transaction-id: transaction-id }) err-not-found))
    )
    (asserts! (is-transaction-participant transaction-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status transaction) status-earnest-deposited) err-invalid-status)

    ;; Transfer earnest money to seller
    (try! (as-contract (stx-transfer? (get balance earnest-balance) tx-sender (get seller transaction))))

    ;; Update transaction status
    (map-set transactions
      { transaction-id: transaction-id }
      (merge transaction {
        status: status-closed,
        closed-at: (some stacks-block-height)
      })
    )

    ;; Clear earnest money balance
    (map-set earnest-money-balance
      { transaction-id: transaction-id }
      { balance: u0 }
    )

    (ok true)
  )
)

;; Cancel transaction and refund earnest money
(define-public (cancel-transaction (transaction-id uint))
  (let
    (
      (transaction (unwrap! (map-get? transactions { transaction-id: transaction-id }) err-not-found))
      (earnest-balance (unwrap! (map-get? earnest-money-balance { transaction-id: transaction-id }) err-not-found))
    )
    (asserts! (is-transaction-participant transaction-id tx-sender) err-unauthorized)
    (asserts! (not (is-eq (get status transaction) status-closed)) err-transaction-closed)

    ;; Refund earnest money to buyer if any was deposited
    (if (> (get balance earnest-balance) u0)
      (try! (as-contract (stx-transfer? (get balance earnest-balance) tx-sender (get buyer transaction))))
      true
    )

    ;; Update transaction status
    (map-set transactions
      { transaction-id: transaction-id }
      (merge transaction {
        status: status-cancelled,
        closed-at: (some stacks-block-height)
      })
    )

    ;; Clear earnest money balance
    (map-set earnest-money-balance
      { transaction-id: transaction-id }
      { balance: u0 }
    )

    (ok true)
  )
)

;; read only functions

;; Get transaction details
(define-read-only (get-transaction (transaction-id uint))
  (ok (unwrap! (map-get? transactions { transaction-id: transaction-id }) err-not-found))
)

;; Get closing costs
(define-read-only (get-closing-costs (transaction-id uint))
  (ok (unwrap! (map-get? closing-costs { transaction-id: transaction-id }) err-not-found))
)

;; Get total closing costs
(define-read-only (get-total-closing-costs (transaction-id uint))
  (calculate-total-closing-costs transaction-id)
)

;; Get earnest money balance
(define-read-only (get-earnest-balance (transaction-id uint))
  (ok (unwrap! (map-get? earnest-money-balance { transaction-id: transaction-id }) err-not-found))
)

;; Get total amount due at closing (purchase price minus earnest money)
(define-read-only (get-amount-due-at-closing (transaction-id uint))
  (let
    (
      (transaction (unwrap! (map-get? transactions { transaction-id: transaction-id }) err-not-found))
    )
    (ok (- (get purchase-price transaction) (get earnest-money-deposited transaction)))
  )
)

;; Get complete invoice details
(define-read-only (get-invoice (transaction-id uint))
  (let
    (
      (transaction (unwrap! (map-get? transactions { transaction-id: transaction-id }) err-not-found))
      (total-closing-costs (unwrap! (calculate-total-closing-costs transaction-id) err-not-found))
    )
    (ok {
      transaction-id: transaction-id,
      property-address: (get property-address transaction),
      buyer: (get buyer transaction),
      seller: (get seller transaction),
      purchase-price: (get purchase-price transaction),
      earnest-money-deposited: (get earnest-money-deposited transaction),
      earnest-money-required: (get earnest-money-required transaction),
      total-closing-costs: total-closing-costs,
      amount-due-at-closing: (- (get purchase-price transaction) (get earnest-money-deposited transaction)),
      status: (get status transaction),
      created-at: (get created-at transaction),
      closed-at: (get closed-at transaction)
    })
  )
)

;; Check if user is authorized participant
(define-read-only (is-participant (transaction-id uint) (participant principal))
  (ok (is-transaction-participant transaction-id participant))
)

;; Get current transaction nonce
(define-read-only (get-transaction-nonce)
  (ok (var-get transaction-nonce))
)
