# HealthForge

A decentralized medical records and healthcare access management system built on the Stacks blockchain.

## Overview

HealthForge provides a secure, transparent, and decentralized solution for managing medical records, healthcare department hierarchies, and practitioner assignments. Built using Clarity smart contracts, it ensures data integrity while maintaining patient privacy and enabling efficient healthcare operations.

## Features

### Core Healthcare Management
- **Medical Records**: Create and manage patient records with expiration dates and transferability controls
- **Department Hierarchy**: Establish medical departments with authority levels and staff management
- **Staff Assignments**: Assign practitioners to departments with role-based access controls
- **Consultation Referrals**: Manage inter-departmental consultations and referrals

### Security & Compliance
- **Access Control**: Role-based permissions for administrators, department heads, and practitioners
- **Input Validation**: Comprehensive validation to prevent malicious or malformed data
- **Authority Levels**: Hierarchical permission system for medical operations
- **Quarantine Management**: Emergency facility isolation with proper protocols

### Administrative Tools
- **Clinical Directives**: Issue and track medical guidelines and protocols
- **Facility Quarantine**: Emergency containment with detailed protocols
- **Consultation Windows**: Configurable time limits for medical consultations
- **Audit Trail**: Immutable record of all healthcare transactions

## Contract Architecture

### Data Structures
- `medical-records` - Patient medical information and metadata
- `department-hierarchy` - Healthcare department organization
- `staff-assignments` - Practitioner-to-department mappings
- `consultation-referrals` - Inter-departmental referral system
- `facility-quarantines` - Emergency facility containment
- `clinical-directives` - Medical guidelines and protocols

### Access Levels
1. **Contract Administrator** - Full system control
2. **Department Head** - Department-level management
3. **Practitioner** - Record access based on assignments

## Getting Started

### Prerequisites
- [Stacks CLI](https://docs.stacks.co/docs/cli) installed
- [Clarinet](https://github.com/hirosystems/clarinet) for local development
- Basic understanding of Clarity smart contracts

## Usage Examples

### Creating a Medical Record
```clarity
(contract-call? .healthforge create-medical-record 
  "PATIENT-001" 
  "Cardiology" 
  u3 
  true 
  (some u1000) 
  "Initial consultation notes")
```

### Establishing a Department
```clarity
(contract-call? .healthforge establish-department 
  "Emergency Medicine" 
  u8 
  none 
  u50 
  true)
```

### Assigning a Practitioner
```clarity
(contract-call? .healthforge assign-practitioner-to-department 
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM 
  u1 
  (some u2000) 
  "Senior Emergency Physician")
```

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 600 | `err-administrator-only` | Action requires administrator privileges |
| 601 | `err-insufficient-credentials` | User lacks required permissions |
| 602 | `err-record-not-found` | Medical record does not exist |
| 603 | `err-department-not-exists` | Department not found |
| 604 | `err-patient-assignment-conflict` | Department at capacity |
| 605 | `err-consultation-forbidden` | Consultation not permitted |
| 606 | `err-medical-protocol-violation` | Protocol violation detected |
| 607 | `err-facility-quarantined` | Facility under quarantine |
| 608 | `err-invalid-input` | Input validation failed |

## Input Validation

The contract includes comprehensive input validation:
- **Strings**: Must be non-empty and within length limits
- **Priority Levels**: Range 1-5 for treatment priority
- **Authority Levels**: Range 1-10 for medical authority
- **Staff Limits**: Maximum 1000 staff per department
- **Durations**: Reasonable block height ranges
- **References**: Validate existence of departments/records

## Security Features

- ✅ Input sanitization and validation
- ✅ Role-based access control
- ✅ Immutable audit trail
- ✅ Emergency quarantine protocols
- ✅ Time-bound consultations
- ✅ Hierarchical permission system

## Development

### Running Tests
```bash
clarinet test
```

### Deploying to Testnet
```bash
clarinet deploy --testnet
```

### Contract Verification
```bash
clarinet check
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Open a Pull Request