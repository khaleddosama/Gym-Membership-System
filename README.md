# Gym Membership System

## Overview

An Oracle database system for managing gym members, trainers, and training session bookings using SQL and PL/SQL.

## Features

- User management, roles, and access control.
- Trainer and member management.
- Training session booking and conflict validation.
- Automatic ID generation and data integrity constraints.
- Fee calculations and trainer performance reports.
- Stored functions, procedures, cursors, and joins.
- Database views and automatic logging using triggers.
- Transaction management, blocking, and deadlock demonstrations.

## Database Tables

- `Trainers` — Trainer information, specialties, and session fees.
- `Members` — Gym member information.
- `TrainingSessions` — Session bookings, dates, fees, and statuses.
- `TrainingSessions_LOG` — Automatic logging of session inserts and updates.

## User Roles

- **Administrator** — Database administration and initial privileges.
- **Manager** — User creation, privilege management, and session monitoring.
- **Developer** — Database design, implementation, and object privileges.
- **Staff** — Session bookings and daily database operations.

## Technologies

- Oracle Database
- Oracle SQL Developer
- SQL & PL/SQL

## Project Structure

```text
Gym-Membership-System/
├── users/
│   └── users.sql
├── database/
│   ├── schema.sql
│   ├── logic.sql
│   └── operations.sql
├── transactions/
│   └── transactions.sql
├── execution-evidence/
└── README.md
```

## Execution Evidence

Screenshots demonstrating database creation, privileges, booking operations, reports, triggers, blocking, and deadlock recovery are available in the `execution-evidence/` directory.

## Project Purpose

Demonstrate relational database design, database security, PL/SQL programming, data integrity, and transaction management through a gym membership system.
