## Overview

This smart contract manages a transparent and immutable record of volunteer activities. Each hour of verified service earns volunteers credit tokens that accumulate in their accounts. These tokens represent real value and can be redeemed through the system for various rewards offered by the NGO.

## Core Features

### Volunteer Management
- Register volunteers with profile information
- Track individual volunteer status and history
- Maintain reputation scores based on service quality

### Credit Token System
- Award tokens for verified volunteer hours
- Track total credits earned per volunteer
- Support fractional credits for partial hours
- Maintain immutable audit trail of all credit transactions

### Hour Logging & Verification
- Log volunteer service sessions with timestamps
- Record activity descriptions and locations
- Admin verification workflow for service claims
- Prevent duplicate or fraudulent hour claims

### Redemption System
- Create redemption opportunities (certifications, stipends, training)
- Set credit costs for each redemption type
- Process redemption requests
- Track redemption history per volunteer

### Administrative Controls
- NGO admin role management
- Set credit-to-hour conversion rates
- Configure redemption catalog
- Emergency pause functionality

## Technical Architecture

Built entirely in Clarity for the Stacks blockchain, this contract uses:
- Principal-based authentication
- Map data structures for efficient storage
- Uint types for precise credit tracking
- Response types for safe error handling

## Usage

### For NGO Administrators
1. Deploy contract and become admin
2. Register volunteers in the system
3. Review and verify submitted volunteer hours
4. Create redemption opportunities
5. Process redemption requests

### For Volunteers
1. Register through admin
2. Submit service hour logs
3. Accumulate verified credits
4. Browse available redemptions
5. Request redemptions using earned credits

## Security Model

- Only registered admins can verify hours and process redemptions
- Volunteers cannot self-verify their service hours
- All credit movements are logged permanently
- Redemption requests require sufficient credit balance
- Contract owner has emergency controls

## Data Integrity

All volunteer activities, credit issuances, and redemptions are recorded on-chain, providing complete transparency and auditability for donors, volunteers, and regulatory bodies.

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run test suite
npm test

# Deploy to devnet
clarinet integrate
```

## Contract Functions

**Public Functions:**
- register-volunteer
- log-volunteer-hours
- verify-volunteer-hours
- request-redemption
- process-redemption
- create-redemption-option
- update-credit-rate

**Read-Only Functions:**
- get-volunteer-info
- get-volunteer-credits
- get-hour-log
- get-redemption-option
- get-total-credits-issued
- is-admin

## License

MIT License - Free to use for any NGO or charitable organization.
