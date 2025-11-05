
A blockchain-based system for tracking and verifying artisan apprenticeships, recording milestones, assessments, and certifications on-chain.

## Overview

The Artisan Apprenticeship Registry provides a transparent and immutable record of apprenticeship programs across various crafts and trades. Masters can register apprentices, track their progress through defined learning stages, conduct assessments, and issue verifiable certifications upon successful completion.

## Core Features

### Apprenticeship Management
- Register new apprentices with detailed craft and program information
- Link apprentices to verified master artisans
- Set duration and required milestone completions
- Track active, paused, and completed apprenticeships

### Progress Tracking
- Record completion of learning milestones and skill modules
- Document practical assessments and evaluations
- Maintain chronological achievement records
- Support multiple concurrent apprenticeships per individual

### Certification System
- Issue blockchain-verified completion certificates
- Record final assessment scores and competencies
- Generate unique certification identifiers
- Enable public verification of credentials

### Master Artisan Registry
- Maintain verified master artisan profiles
- Track specializations and teaching history
- Record apprentice success rates
- Manage authorization and reputation

## Technical Architecture

### Data Structures
- **Apprenticeships**: Complete program records with status tracking
- **Milestones**: Individual achievement markers with timestamps
- **Certifications**: Final credentials with verification data
- **Masters**: Authorized instructor profiles
- **Assessments**: Evaluation records and scoring

### Access Controls
- Only registered masters can create apprenticeships
- Masters can only modify their own apprentice records
- Contract owner manages master registrations
- Public read access for verification purposes

## Usage Scenarios

1. **Woodworking Guild**: Track traditional carpentry apprenticeships from basic joinery through advanced furniture making
2. **Blacksmith Collective**: Record metalworking skill progression and forge safety certifications
3. **Textile Artisan Network**: Document weaving, dyeing, and pattern-making apprenticeships
4. **Stone Masonry Association**: Monitor multi-year masonry training programs
5. **Glassblowing Studio**: Manage intensive skill-building rotations

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Node.js for testing framework

### Installation

```bash
# Clone or navigate to project
cd artisan-apprenticeship-registry

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Contract Functions

### Administrative
- `register-master`: Add verified master artisans
- `update-master-status`: Modify master authorization
- `transfer-ownership`: Change contract administrator

### Apprenticeship Operations
- `create-apprenticeship`: Start new training program
- `record-milestone`: Log completed learning stage
- `submit-assessment`: Document evaluation results
- `update-status`: Modify apprenticeship state
- `issue-certification`: Generate completion credential

### Query Functions
- `get-apprenticeship`: Retrieve program details
- `get-certification`: Verify completion credentials
- `get-master-info`: View artisan profile
- `get-milestone`: Check achievement records
- `count-apprenticeships`: Statistics by master or apprentice

## License

MIT
