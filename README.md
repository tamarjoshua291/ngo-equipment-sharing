
A blockchain-based solution enabling nonprofit organizations to share tools, vehicles, and machinery through verified bookings on the Stacks blockchain.

## Overview

This platform addresses the challenge nonprofits face when expensive equipment sits idle while other organizations desperately need similar resources. By creating a trustless, transparent sharing economy, NGOs can maximize asset utilization, reduce operational costs, and allocate more funds toward their core missions.

## Core Features

### Equipment Management
- Register tools, vehicles, and machinery with detailed specifications
- Track availability, maintenance schedules, and usage history
- Set daily rental rates and security deposits
- Automatic status updates based on booking lifecycle

### Verified Booking System
- Reserve equipment with upfront payment and deposit
- Secure fund escrow during rental periods
- Automated refund processing for cancelled bookings
- Protection against double-booking conflicts

### Organization Registry
- Verified NGO registration with reputation tracking
- Performance metrics based on booking history
- Transparent activity logs for all participants

### Financial Settlement
- Automated payment distribution upon completion
- Deposit returns for undamaged equipment
- Dispute resolution through time-based rules
- Clear audit trail for financial transactions

## Technical Architecture

Built entirely in Clarity smart contracts on Stacks blockchain, ensuring:
- Immutable booking records
- Transparent financial transactions
- Trustless equipment sharing
- Decentralized governance

## Contract Functions

### Registration
- `register-ngo`: Onboard verified nonprofit organizations
- `register-equipment`: Add shareable assets to the platform

### Booking Operations
- `create-booking`: Reserve equipment with payment
- `confirm-pickup`: Validate equipment handover
- `confirm-return`: Complete rental cycle
- `cancel-booking`: Handle cancellations with refunds

### Administrative
- `update-equipment-rate`: Adjust pricing
- `mark-equipment-maintenance`: Schedule downtime
- `resolve-dispute`: Handle conflict resolution

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for transactions
- Verified NGO status

### Installation

```bash
clarinet check
clarinet test
```

### Usage Example

1. Register your organization
2. List available equipment
3. Browse and book needed tools
4. Complete rental with automatic settlement

## Security Considerations

- All payments held in escrow
- Equipment owners retain control
- Transparent dispute resolution
- Immutable transaction history

## Development

```bash
# Verify contract syntax
clarinet check

# Run test suite
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

## License

MIT License - Built for the nonprofit community
