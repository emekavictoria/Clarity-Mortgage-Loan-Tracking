### Clarity Mortgage & Loan Tracking Smart Contract - README

## Overview

This is a robust Clarity smart contract designed for the Stacks blockchain that enables comprehensive mortgage and loan tracking. It allows contract owners to create loans, borrowers to make payments, and provides real-time tracking of loan status, payment history, and remaining balances.

## Features

- **Loan Creation**: Create loans with customizable principal, interest rate, and term
- **Payment Tracking**: Record and track individual payments with timestamps
- **Amortization Calculation**: Automatic monthly payment calculation using amortization formula
- **Balance Management**: Real-time calculation of remaining balance after each payment
- **Status Management**: Track loan status (active, paid-off, closed)
- **Payment History**: Complete payment history with amounts and dates
- **Authorization**: Role-based access control (owner vs. borrower)
- **Error Handling**: Comprehensive error codes for all failure scenarios


## Data Structures

### Loans Map

```plaintext
{
  loan-id: uint,
  borrower: principal,
  principal-amount: uint,
  interest-rate: uint (in basis points, 0-1200),
  term-months: uint,
  start-block: uint,
  monthly-payment: uint,
  total-paid: uint,
  payment-count: uint,
  status: "active" | "paid-off" | "closed",
  created-at: uint
}
```

### Payments Map

```plaintext
{
  loan-id: uint,
  payment-num: uint,
  amount: uint,
  paid-at: uint,
  remaining-balance: uint
}
```

## Public Functions

### `create-loan`

Creates a new loan for a borrower.

**Parameters:**

- `borrower` (principal): Borrower's wallet address
- `principal-amount` (uint): Loan amount in microSTX
- `interest-rate` (uint): Annual interest rate in basis points (0-1200)
- `term-months` (uint): Loan term in months


**Returns:** `(ok loan-id)` or error

**Requirements:**

- Caller must be contract owner
- Principal amount must be > 0
- Interest rate must be between 0-1200 basis points
- Term must be > 0 months


**Example:**

```plaintext
(create-loan 'SP2JXKMXNP7R3SDQV34C4HY8N77WY5D7JCMP69N7J u100000000 u500 u360)
;; Creates a $1M loan at 5% annual interest for 30 years
```

### `make-payment`

Records a payment toward a loan.

**Parameters:**

- `loan-id` (uint): ID of the loan
- `amount` (uint): Payment amount in microSTX


**Returns:** `(ok { payment-num, new-balance })` or error

**Requirements:**

- Caller must be the borrower
- Amount must be > 0
- Loan must be in "active" status


**Example:**

```plaintext
(make-payment u0 u5000000)
;; Borrower makes a $50,000 payment on loan 0
```

### `close-loan`

Closes a loan (admin only).

**Parameters:**

- `loan-id` (uint): ID of the loan to close


**Returns:** `(ok true)` or error

**Requirements:**

- Caller must be contract owner


## Read-Only Functions

### `get-loan`

Retrieves complete loan details.

**Parameters:** `loan-id` (uint)

**Returns:** Loan data or none

### `get-payment`

Retrieves a specific payment record.

**Parameters:**

- `loan-id` (uint)
- `payment-num` (uint)


**Returns:** Payment data or none

### `get-loan-status`

Gets the current status of a loan.

**Parameters:** `loan-id` (uint)

**Returns:** `(ok status)` or error

### `get-amount-owed`

Calculates the remaining balance on a loan.

**Parameters:** `loan-id` (uint)

**Returns:** `(ok remaining-balance)` or error

### `get-payment-count`

Gets the total number of payments made on a loan.

**Parameters:** `loan-id` (uint)

**Returns:** `(ok payment-count)` or error

## Error Codes

| Code | Meaning | Scenario
|-----|-----|-----
| u401 | Unauthorized | Caller lacks required permissions
| u400 | Invalid Amount | Amount is zero or negative
| u404 | Loan Not Found | Loan ID doesn't exist
| u402 | Insufficient Balance | Payment exceeds remaining balance
| u403 | Invalid Rate | Interest rate outside 0-1200 basis points


## Usage Example

```plaintext
;; 1. Owner creates a loan
(create-loan 'SP2JXKMXNP7R3SDQV34C4HY8N77WY5D7JCMP69N7J u100000000 u600 u360)
;; Returns: (ok u0) - Loan ID 0 created

;; 2. Borrower checks loan details
(get-loan u0)
;; Returns: Full loan information

;; 3. Borrower makes a payment
(make-payment u0 u5000000)
;; Returns: (ok { payment-num: u1, new-balance: u95000000 })

;; 4. Check remaining balance
(get-amount-owed u0)
;; Returns: (ok u95000000)

;; 5. Check payment history
(get-payment u0 u1)
;; Returns: Payment details with timestamp
```

## Interest Rate Reference

Interest rates are specified in basis points (1 basis point = 0.01%):

| Annual Rate | Basis Points
|-----|-----|-----
| 3% | 300
| 5% | 500
| 6% | 600
| 7% | 700
| 10% | 1000


## Security Considerations

✅ **Authorization Checks**: All sensitive operations verify caller identity
✅ **Input Validation**: All parameters validated before processing
✅ **Error Handling**: Comprehensive error codes prevent silent failures
✅ **Immutable Records**: Payment history cannot be modified
✅ **Status Verification**: Prevents payments on closed/paid-off loans

## Deployment

1. Deploy contract to Stacks testnet or mainnet
2. Contract owner is set to `tx-sender` at deployment
3. Owner can create loans and close accounts
4. Borrowers can make payments and query their loan status


## Gas Optimization

- Payment count tracked in loan data (no recursive counting)
- Efficient map-based storage for O(1) lookups
- Minimal computation in read-only functions
- Simplified amortization formula for gas efficiency


## Future Enhancements

- Multi-signature approval for large loans
- Automated payment scheduling
- Late payment penalties
- Loan refinancing options
- Integration with price feeds for dynamic rates
