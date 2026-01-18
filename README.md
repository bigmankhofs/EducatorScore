# EducatorScore

A decentralized educator reputation system built on the Stacks blockchain using Clarity smart contracts. This protocol tracks course completion rates, student outcomes, and knowledge verification through on-chain assessment oracles.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Data Structures](#data-structures)
- [Deployment Guide](#deployment-guide)
- [Security Considerations](#security-considerations)
- [Error Codes](#error-codes)
- [License](#license)

## Overview

EducatorScore provides a trustless, transparent system for tracking and verifying educator performance in online learning environments. By leveraging blockchain technology, the platform ensures that:

- Educator credentials and performance metrics are immutable and publicly verifiable
- Student outcomes are tracked transparently through oracle-verified assessments
- Reputation scores are calculated algorithmically based on actual completion rates
- Course data and enrollment records cannot be tampered with

## Features

### Educator Management
- Self-registration for educators with unique ID assignment
- Profile management including name and verification status
- Automatic reputation scoring based on student outcomes
- Track total courses, students, and completion statistics

### Course Management
- Create and manage educational courses
- Track enrollment and completion counts
- Calculate average outcome scores per course
- Ability to deactivate courses while preserving historical data

### Student Enrollment
- Permissionless course enrollment
- Track enrollment timestamps and completion status
- Record individual outcome scores per enrollment
- Prevent duplicate enrollments

### Oracle-Based Assessment
- Authorized oracle system for knowledge verification
- Submit verified assessment scores (0-100 scale)
- Automatic statistics updates upon assessment submission
- Track oracle activity and assessment counts

### Reputation System
- Dynamic reputation scores based on completion rates
- Precision scoring with percentage calculations (scaled by 100)
- Automatic reputation updates on course completions
- Verified educator status for enhanced trust

## Technical Specifications

| Property | Value |
|----------|-------|
| Blockchain | Stacks |
| Smart Contract Language | Clarity |
| Version | 1.0.0 |
| Score Range | 0-100 |
| Precision Factor | 10000 (for percentage calculations) |

### Contract Architecture

```
EducatorScore/
├── contracts/
│   └── EducatorScore.clar    # Main contract
├── tests/                     # Test files
├── settings/                  # Deployment settings
├── Clarinet.toml             # Project configuration
└── package.json              # Node dependencies
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-username/EducatorScore.git
cd EducatorScore
```

2. Install dependencies:
```bash
cd EducatorScore_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

Or using vitest:
```bash
npm test
```

## Usage Examples

### Register as an Educator

```clarity
;; Register with your name (max 64 ASCII characters)
(contract-call? .EducatorScore register-educator "Dr. Alice Smith")
;; Returns: (ok u1) - your educator ID
```

### Create a Course

```clarity
;; Create a new course (must be a registered educator)
(contract-call? .EducatorScore create-course
    "Introduction to Blockchain"
    "A comprehensive course covering blockchain fundamentals, consensus mechanisms, and smart contracts")
;; Returns: (ok u1) - the course ID
```

### Enroll in a Course

```clarity
;; Enroll in course ID 1
(contract-call? .EducatorScore enroll-in-course u1)
;; Returns: (ok true)
```

### Complete a Course

```clarity
;; Mark course as completed (self-report)
(contract-call? .EducatorScore complete-course u1)
;; Returns: (ok true)
```

### Oracle Assessment Submission

```clarity
;; Submit assessment score (authorized oracles only)
(contract-call? .EducatorScore submit-assessment u1 'ST1STUDENT... u85)
;; Returns: (ok u1) - assessment ID
```

### Query Educator Reputation

```clarity
;; Get educator's reputation score
(contract-call? .EducatorScore get-reputation-score 'ST1EDUCATOR...)
;; Returns: (ok u75) - reputation score (0-100)

;; Get detailed completion rate (scaled by 100)
(contract-call? .EducatorScore get-educator-completion-rate 'ST1EDUCATOR...)
;; Returns: (ok u7500) - 75.00% completion rate
```

## Contract Functions

### Public Functions

| Function | Parameters | Description | Access |
|----------|------------|-------------|--------|
| `register-educator` | `name: string-ascii(64)` | Register a new educator profile | Anyone |
| `create-course` | `title: string-ascii(128), description: string-ascii(256)` | Create a new course | Registered Educators |
| `enroll-in-course` | `course-id: uint` | Enroll in an active course | Anyone |
| `complete-course` | `course-id: uint` | Mark enrolled course as completed | Enrolled Students |
| `deactivate-course` | `course-id: uint` | Deactivate a course | Course Educator |
| `authorize-oracle` | `oracle: principal, name: string-ascii(64)` | Add authorized assessment oracle | Contract Owner |
| `deauthorize-oracle` | `oracle: principal` | Remove oracle authorization | Contract Owner |
| `submit-assessment` | `course-id: uint, student: principal, score: uint` | Submit verified assessment | Authorized Oracles |
| `verify-educator` | `educator-principal: principal` | Mark educator as verified | Contract Owner |

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-educator` | `educator-principal` | `educator-data` or `none` | Get educator profile |
| `get-course` | `course-id` | `course-data` or `none` | Get course details |
| `get-enrollment` | `course-id, student` | `enrollment-data` or `none` | Get enrollment record |
| `get-assessment` | `assessment-id` | `assessment-data` or `none` | Get assessment details |
| `get-oracle` | `oracle` | `oracle-data` or `none` | Get oracle information |
| `is-enrolled` | `course-id, student` | `bool` | Check enrollment status |
| `get-educator-completion-rate` | `educator-principal` | `(ok uint)` or error | Get completion rate (x100) |
| `get-course-completion-rate` | `course-id` | `(ok uint)` or error | Get course completion rate |
| `is-oracle-authorized` | `oracle` | `bool` | Check oracle authorization |
| `get-reputation-score` | `educator-principal` | `(ok uint)` or error | Get reputation score |
| `get-educator-course-at-index` | `educator-principal, index` | `course-id` or `none` | Get course ID by index |
| `get-educator-total-courses` | `educator-principal` | `uint` | Get total course count |
| `get-contract-owner` | none | `principal` | Get contract owner address |

## Data Structures

### Educator Profile
```clarity
{
    educator-id: uint,
    name: (string-ascii 64),
    total-courses: uint,
    total-students: uint,
    total-completions: uint,
    reputation-score: uint,
    verified: bool,
    created-at: uint
}
```

### Course
```clarity
{
    educator: principal,
    title: (string-ascii 128),
    description: (string-ascii 256),
    enrolled-count: uint,
    completed-count: uint,
    avg-outcome-score: uint,
    active: bool,
    created-at: uint
}
```

### Enrollment
```clarity
{
    enrolled-at: uint,
    completed: bool,
    completed-at: uint,
    outcome-score: uint
}
```

### Assessment
```clarity
{
    course-id: uint,
    student: principal,
    oracle: principal,
    score: uint,
    verified: bool,
    created-at: uint
}
```

### Oracle
```clarity
{
    name: (string-ascii 64),
    active: bool,
    assessments-submitted: uint
}
```

## Deployment Guide

### Local Development (Devnet)

1. Start a local Clarinet console:
```bash
cd EducatorScore_contract
clarinet console
```

2. The contract will be automatically deployed to the devnet environment.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure your deployment settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Setup

1. Authorize initial oracles:
```clarity
(contract-call? .EducatorScore authorize-oracle 'SP1ORACLE... "Primary Assessment Oracle")
```

2. Verify initial educators (optional):
```clarity
(contract-call? .EducatorScore verify-educator 'SP1EDUCATOR...)
```

## Security Considerations

### Access Control
- **Contract Owner**: Only the deploying address can authorize/deauthorize oracles and verify educators
- **Educators**: Can only modify their own courses
- **Oracles**: Must be explicitly authorized before submitting assessments
- **Students**: Can only complete courses they are enrolled in

### Input Validation
- Score bounds enforced (0-100)
- Non-empty name and title validation
- Duplicate enrollment prevention
- Duplicate educator registration prevention

### Known Limitations
- **Self-Reported Completion**: Students can mark courses complete without oracle verification; oracle assessment is separate
- **No Course Editing**: Once created, course details cannot be modified (only deactivated)
- **Single Score Per Enrollment**: Only one assessment score is stored per enrollment (latest overwrites)
- **No Stake/Incentive Mechanism**: No economic incentives built into the current version

### Recommendations
- Always verify oracle addresses before authorization
- Implement off-chain validation for oracle assessment sources
- Consider rate limiting for high-volume deployments
- Monitor for unusual enrollment/completion patterns

### Audit Status
This contract has not been formally audited. Use at your own risk on mainnet.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR-NOT-AUTHORIZED` | Caller lacks permission for this action |
| u101 | `ERR-EDUCATOR-NOT-FOUND` | Educator profile does not exist |
| u102 | `ERR-COURSE-NOT-FOUND` | Course does not exist or is inactive |
| u103 | `ERR-STUDENT-NOT-ENROLLED` | Student is not enrolled in the course |
| u104 | `ERR-ALREADY-ENROLLED` | Student is already enrolled in the course |
| u105 | `ERR-COURSE-ALREADY-EXISTS` | Course already exists (unused) |
| u106 | `ERR-EDUCATOR-ALREADY-EXISTS` | Educator is already registered |
| u107 | `ERR-INVALID-SCORE` | Score exceeds maximum allowed (100) |
| u108 | `ERR-ASSESSMENT-NOT-FOUND` | Assessment record not found |
| u109 | `ERR-ORACLE-NOT-AUTHORIZED` | Oracle is not authorized or inactive |
| u110 | `ERR-ALREADY-COMPLETED` | Course has already been marked complete |
| u111 | `ERR-INVALID-INPUT` | Invalid input (empty name/title) |

## License

This project is open source. Please check the repository for specific licensing terms.

---

Built with Clarity on Stacks
