# Event Liability Insurance and Risk Management System

A comprehensive Clarity smart contract system for managing event liability insurance, risk assessment, and claims processing on the Stacks blockchain.

## Overview

This system provides a complete solution for event organizers, insurance providers, and attendees to manage event-related risks and insurance claims through smart contracts.

## Core Components

### 1. Event Management Contract (`event-management.clar`)
- Event registration and planning
- Risk assessment scoring
- Event status tracking
- Organizer verification

### 2. Insurance Policy Contract (`insurance-policy.clar`)
- Policy creation and management
- Premium calculations
- Coverage verification
- Policy status updates

### 3. Vendor Coordination Contract (`vendor-coordination.clar`)
- Vendor registration and verification
- Insurance requirement tracking
- Compliance monitoring
- Vendor performance scoring

### 4. Safety Monitoring Contract (`safety-monitoring.clar`)
- Real-time safety incident reporting
- Attendee check-in/check-out
- Emergency response coordination
- Safety metric tracking

### 5. Claims Processing Contract (`claims-processing.clar`)
- Claim submission and validation
- Damage assessment
- Automated claim processing
- Settlement distribution

## Key Features

- **Risk Assessment**: Automated risk scoring based on event type, size, and historical data
- **Insurance Verification**: Real-time verification of vendor and event insurance coverage
- **Incident Response**: Immediate incident reporting and response coordination
- **Claims Processing**: Streamlined claim submission and automated processing
- **Post-Event Analysis**: Comprehensive evaluation and improvement recommendations

## Data Types

- **Events**: Comprehensive event information with risk profiles
- **Policies**: Insurance policy details with coverage limits
- **Vendors**: Vendor information with insurance verification
- **Incidents**: Safety incidents with severity levels
- **Claims**: Insurance claims with processing status

## Security Features

- Multi-signature requirements for high-value operations
- Role-based access control
- Automated compliance checking
- Immutable audit trails

## Getting Started

1. Deploy contracts in the following order:
    - event-management.clar
    - insurance-policy.clar
    - vendor-coordination.clar
    - safety-monitoring.clar
    - claims-processing.clar

2. Initialize system parameters
3. Register initial event organizers and insurance providers
4. Begin event registration and risk assessment

## Testing

Run the test suite with:
\`\`\`bash
npm test
\`\`\`

Tests cover all contract functions, edge cases, and integration scenarios.
