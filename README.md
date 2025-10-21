# PropInvoice

PropInvoice is a real estate transaction invoicing protocol with earnest money tracking and closing cost calculations, built on the Stacks blockchain using Clarity smart contracts.

## Description

PropInvoice provides a decentralized solution for managing real estate transactions, including earnest money deposits, closing costs tracking, and comprehensive invoice generation. The protocol ensures transparent, secure, and immutable record-keeping for property transactions on the blockchain.

## Features

- **Transaction Management**: Create and manage real estate transactions with detailed property and party information
- **Earnest Money Deposits**: Secure STX deposits held in escrow until transaction completion
- **Closing Cost Tracking**: Comprehensive tracking of all closing costs including title insurance, appraisal, inspection, attorney fees, and more
- **Participant Authorization**: Automatic authorization system for buyers, sellers, and transaction creators
- **Transaction Status Management**: Track transactions through their lifecycle (pending, earnest deposited, closed, cancelled)
- **Invoice Generation**: Complete invoice details with purchase price, earnest money, closing costs, and amounts due
- **Refund Mechanism**: Automatic earnest money refunds for cancelled transactions
- **Read-Only Query Functions**: Multiple query functions for retrieving transaction details and calculating totals

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity v3
- **Contract Version**: 1.0.0
- **Currency**: STX (Stacks tokens)
- **Block Height Tracking**: Utilizes Stacks block height for timestamp tracking

### Contract Architecture

The PropInvoice contract utilizes four primary data structures:

1. **Transactions Map**: Stores core transaction details including property address, parties, prices, and status
2. **Closing Costs Map**: Tracks itemized closing costs for each transaction
3. **Earnest Money Balance Map**: Maintains the current balance of deposited earnest money
4. **Transaction Participants Map**: Manages authorization for transaction participants

### Transaction Status Flow

```
Pending (1) -> Earnest Deposited (2) -> Closed (3)
            \                         /
             -> Cancelled (4) <------
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PropInvoice
```

2. Install dependencies:
```bash
cd PropInvoice_contract
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating a Transaction

```clarity
(contract-call? .PropInvoice create-transaction
  "123 Main Street, City, ST 12345"  ;; property-address
  'ST1BUYER123...                     ;; buyer principal
  'ST1SELLER456...                    ;; seller principal
  u500000000000                       ;; purchase-price (500,000 STX in micro-STX)
  u25000000000                        ;; earnest-money-required (25,000 STX)
)
```

### Depositing Earnest Money

```clarity
(contract-call? .PropInvoice deposit-earnest-money
  u0                    ;; transaction-id
  u25000000000          ;; amount (25,000 STX)
)
```

### Setting Closing Costs

```clarity
(contract-call? .PropInvoice set-closing-costs
  u0                    ;; transaction-id
  u2000000000           ;; title-insurance
  u500000000            ;; appraisal-fee
  u300000000            ;; inspection-fee
  u1500000000           ;; attorney-fee
  u100000000            ;; recording-fee
  u2500000000           ;; transfer-tax
  u200000000            ;; other-fees
)
```

### Closing a Transaction

```clarity
(contract-call? .PropInvoice close-transaction
  u0                    ;; transaction-id
)
```

### Querying Transaction Details

```clarity
;; Get complete invoice
(contract-call? .PropInvoice get-invoice u0)

;; Get transaction details
(contract-call? .PropInvoice get-transaction u0)

;; Get total closing costs
(contract-call? .PropInvoice get-total-closing-costs u0)

;; Get earnest money balance
(contract-call? .PropInvoice get-earnest-balance u0)

;; Get amount due at closing
(contract-call? .PropInvoice get-amount-due-at-closing u0)
```

## Contract Functions Documentation

### Public Functions

#### create-transaction
Creates a new real estate transaction record.

**Parameters:**
- `property-address` (string-ascii 256): Full property address
- `buyer` (principal): Buyer's Stacks address
- `seller` (principal): Seller's Stacks address
- `purchase-price` (uint): Total purchase price in micro-STX
- `earnest-money-required` (uint): Required earnest money deposit in micro-STX

**Returns:** `(ok uint)` - Transaction ID on success

**Requirements:**
- Purchase price must be greater than 0
- Earnest money required must be greater than 0
- Earnest money must not exceed purchase price

#### deposit-earnest-money
Deposits earnest money for a transaction (buyer only).

**Parameters:**
- `transaction-id` (uint): The transaction identifier
- `amount` (uint): Amount to deposit in micro-STX

**Returns:** `(ok uint)` - New balance on success

**Requirements:**
- Caller must be the buyer
- Transaction must not be closed or cancelled
- Amount must be greater than 0
- Buyer must have sufficient STX balance

#### set-closing-costs
Sets or updates closing costs for a transaction (authorized participants only).

**Parameters:**
- `transaction-id` (uint): The transaction identifier
- `title-insurance` (uint): Title insurance cost
- `appraisal-fee` (uint): Property appraisal fee
- `inspection-fee` (uint): Inspection fee
- `attorney-fee` (uint): Attorney/legal fees
- `recording-fee` (uint): Recording fees
- `transfer-tax` (uint): Transfer tax amount
- `other-fees` (uint): Other miscellaneous fees

**Returns:** `(ok bool)` - True on success

**Requirements:**
- Caller must be an authorized participant
- Transaction must not be closed

#### close-transaction
Closes a transaction and transfers earnest money to seller.

**Parameters:**
- `transaction-id` (uint): The transaction identifier

**Returns:** `(ok bool)` - True on success

**Requirements:**
- Caller must be an authorized participant
- Transaction status must be "earnest deposited"
- Required earnest money must be fully deposited

#### cancel-transaction
Cancels a transaction and refunds earnest money to buyer.

**Parameters:**
- `transaction-id` (uint): The transaction identifier

**Returns:** `(ok bool)` - True on success

**Requirements:**
- Caller must be an authorized participant
- Transaction must not already be closed

### Read-Only Functions

#### get-transaction
Retrieves complete transaction details.

**Parameters:**
- `transaction-id` (uint): The transaction identifier

**Returns:** Transaction record including all fields

#### get-closing-costs
Retrieves itemized closing costs for a transaction.

**Parameters:**
- `transaction-id` (uint): The transaction identifier

**Returns:** Closing costs record with all fee categories

#### get-total-closing-costs
Calculates and returns the sum of all closing costs.

**Parameters:**
- `transaction-id` (uint): The transaction identifier

**Returns:** `(ok uint)` - Total closing costs

#### get-earnest-balance
Retrieves the current earnest money balance.

**Parameters:**
- `transaction-id` (uint): The transaction identifier

**Returns:** Balance record

#### get-amount-due-at-closing
Calculates the amount due at closing (purchase price minus earnest money deposited).

**Parameters:**
- `transaction-id` (uint): The transaction identifier

**Returns:** `(ok uint)` - Amount due at closing

#### get-invoice
Generates a complete invoice with all transaction details.

**Parameters:**
- `transaction-id` (uint): The transaction identifier

**Returns:** Comprehensive invoice record including:
- Transaction ID and property address
- Buyer and seller principals
- Purchase price and earnest money details
- Total closing costs
- Amount due at closing
- Status and timestamps

#### is-participant
Checks if a principal is an authorized participant.

**Parameters:**
- `transaction-id` (uint): The transaction identifier
- `participant` (principal): Address to check

**Returns:** `(ok bool)` - Authorization status

#### get-transaction-nonce
Returns the current transaction counter.

**Returns:** `(ok uint)` - Current nonce value

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `PropInvoice_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet integrate
```

3. Or deploy using the Stacks CLI:
```bash
stx deploy_contract PropInvoice PropInvoice_contract/contracts/PropInvoice.clar --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `PropInvoice_contract/settings/Mainnet.toml`

2. Thoroughly test on testnet before mainnet deployment

3. Deploy using the Stacks CLI with your mainnet credentials:
```bash
stx deploy_contract PropInvoice PropInvoice_contract/contracts/PropInvoice.clar
```

4. Verify the contract deployment on a Stacks explorer

### Devnet (Local) Testing

1. Start Clarinet console:
```bash
clarinet console
```

2. Interact with the contract in the REPL environment

## Security Notes

### Access Control
- Only the buyer can deposit earnest money
- Only authorized participants (buyer, seller, transaction creator) can modify closing costs, close, or cancel transactions
- The contract holds earnest money in escrow until closing or cancellation

### Fund Safety
- Earnest money deposits are transferred from buyer to the contract using `stx-transfer?`
- Funds are only released to the seller upon successful closing or refunded to the buyer upon cancellation
- The contract uses `as-contract` context to ensure proper fund custody

### Transaction Integrity
- Transactions cannot be closed without depositing the required earnest money
- Once closed, transactions cannot be modified
- Status transitions are strictly enforced to prevent invalid state changes

### Error Handling
The contract implements comprehensive error codes:
- `u100`: Owner-only operation
- `u101`: Transaction not found
- `u102`: Unauthorized access
- `u103`: Transaction already exists
- `u104`: Invalid amount
- `u105`: Insufficient balance
- `u106`: Transaction already closed
- `u107`: Transaction not closed
- `u108`: Invalid status

### Best Practices
- Always verify transaction details before depositing earnest money
- Ensure all parties agree on closing costs before closing the transaction
- Keep transaction IDs secure and reference them accurately
- Monitor transaction status throughout the lifecycle
- Verify sufficient STX balance before attempting deposits

### Audit Recommendations
- Conduct thorough security audits before mainnet deployment
- Test all transaction flows extensively on testnet
- Verify proper authorization checks for all public functions
- Review STX transfer mechanisms for edge cases
- Test cancellation and refund scenarios comprehensively

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Transaction or record not found |
| u102 | err-unauthorized | Caller not authorized for this operation |
| u103 | err-already-exists | Transaction already exists |
| u104 | err-invalid-amount | Invalid amount specified |
| u105 | err-insufficient-balance | Insufficient balance for operation |
| u106 | err-transaction-closed | Transaction is already closed |
| u107 | err-transaction-not-closed | Transaction must be closed first |
| u108 | err-invalid-status | Invalid transaction status for operation |

## License

Please refer to the repository license file for licensing information.

## Contributing

Contributions are welcome. Please submit pull requests with comprehensive tests and documentation updates.

## Support

For questions, issues, or feature requests, please open an issue in the repository.
