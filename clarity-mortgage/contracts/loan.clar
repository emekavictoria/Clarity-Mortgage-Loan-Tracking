;; Mortgage and Loan Tracking Smart Contract
;; Robust implementation with full feature set

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-INVALID-AMOUNT (err u400))
(define-constant ERR-LOAN-NOT-FOUND (err u404))
(define-constant ERR-INSUFFICIENT-BALANCE (err u402))
(define-constant ERR-INVALID-RATE (err u403))

;; Data Structures
(define-map loans
  { loan-id: uint }
  {
    borrower: principal,
    principal-amount: uint,
    interest-rate: uint,
    term-months: uint,
    start-block: uint,
    monthly-payment: uint,
    total-paid: uint,
    payment-count: uint,
    status: (string-ascii 10),
    created-at: uint
  }
)

(define-map payments
  { loan-id: uint, payment-num: uint }
  {
    amount: uint,
    paid-at: uint,
    remaining-balance: uint
  }
)

(define-data-var next-loan-id uint u0)

;; Create a new loan
(define-public (create-loan (borrower principal) (principal-amount uint) (interest-rate uint) (term-months uint))
  (let
    (
      (loan-id (var-get next-loan-id))
      (monthly-payment (calculate-monthly-payment principal-amount interest-rate term-months))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> principal-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (and (>= interest-rate u0) (<= interest-rate u1200)) ERR-INVALID-RATE)
    (asserts! (> term-months u0) ERR-INVALID-AMOUNT)
    
    (map-set loans
      { loan-id: loan-id }
      {
        borrower: borrower,
        principal-amount: principal-amount,
        interest-rate: interest-rate,
        term-months: term-months,
        start-block: block-height,
        monthly-payment: monthly-payment,
        total-paid: u0,
        payment-count: u0,
        status: "active",
        created-at: block-height
      }
    )
    
    (var-set next-loan-id (+ loan-id u1))
    (ok loan-id)
  )
)

;; Record a payment
(define-public (make-payment (loan-id uint) (amount uint))
  (let
    (
      (loan (unwrap! (map-get? loans { loan-id: loan-id }) ERR-LOAN-NOT-FOUND))
      (payment-num (+ u1 (get payment-count loan)))
      (remaining (calculate-remaining-balance loan-id))
    )
    (asserts! (is-eq tx-sender (get borrower loan)) ERR-UNAUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (is-eq (get status loan) "active") ERR-INVALID-AMOUNT)
    
    (map-set payments
      { loan-id: loan-id, payment-num: payment-num }
      {
        amount: amount,
        paid-at: block-height,
        remaining-balance: (if (>= remaining amount) (- remaining amount) u0)
      }
    )
    
    (map-set loans
      { loan-id: loan-id }
      (merge loan { 
        total-paid: (+ (get total-paid loan) amount),
        payment-count: payment-num,
        status: (if (<= remaining amount) "paid-off" "active")
      })
    )
    
    (ok { payment-num: payment-num, new-balance: (if (>= remaining amount) (- remaining amount) u0) })
  )
)

;; Get loan details
(define-read-only (get-loan (loan-id uint))
  (map-get? loans { loan-id: loan-id })
)

;; Get payment history
(define-read-only (get-payment (loan-id uint) (payment-num uint))
  (map-get? payments { loan-id: loan-id, payment-num: payment-num })
)

;; Calculate monthly payment using simplified amortization
(define-private (calculate-monthly-payment (principal uint) (annual-rate uint) (months uint))
  (let
    (
      (monthly-rate (/ annual-rate u1200))
    )
    (if (is-eq monthly-rate u0)
      (/ principal months)
      (/ (* principal (+ monthly-rate u1)) (- u1 (/ u1 (pow (+ monthly-rate u1) months))))
    )
  )
)

;; Calculate remaining balance
(define-private (calculate-remaining-balance (loan-id uint))
  (let
    (
      (loan (unwrap! (map-get? loans { loan-id: loan-id }) u0))
      (total-owed (* (get monthly-payment loan) (get term-months loan)))
    )
    (if (>= (get total-paid loan) total-owed)
      u0
      (- total-owed (get total-paid loan))
    )
  )
)

;; Get loan status
(define-read-only (get-loan-status (loan-id uint))
  (match (map-get? loans { loan-id: loan-id })
    loan (ok (get status loan))
    ERR-LOAN-NOT-FOUND
  )
)

;; Get total amount owed
(define-read-only (get-amount-owed (loan-id uint))
  (match (map-get? loans { loan-id: loan-id })
    loan (ok (calculate-remaining-balance loan-id))
    ERR-LOAN-NOT-FOUND
  )
)

;; Get payment count
(define-read-only (get-payment-count (loan-id uint))
  (match (map-get? loans { loan-id: loan-id })
    loan (ok (get payment-count loan))
    ERR-LOAN-NOT-FOUND
  )
)

;; Close a loan (admin only)
(define-public (close-loan (loan-id uint))
  (let
    (
      (loan (unwrap! (map-get? loans { loan-id: loan-id }) ERR-LOAN-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    
    (map-set loans
      { loan-id: loan-id }
      (merge loan { status: "closed" })
    )
    
    (ok true)
  )
)