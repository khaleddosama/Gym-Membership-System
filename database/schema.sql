
-- 1. Tables and sequences

-- Run as GYM_DEVELOPER. Create the trainers table and generate trainer IDs.
CREATE SEQUENCE trainers_seq
    START WITH 1
    INCREMENT BY 1;

CREATE TABLE Trainers (
    TrainerID  NUMBER DEFAULT trainers_seq.NEXTVAL,
    Name       VARCHAR2(100) NOT NULL,
    Specialty  VARCHAR2(100) NOT NULL,
    SessionFee NUMBER(10,2) NOT NULL,
    CONSTRAINT trainers_pk PRIMARY KEY (TrainerID),
    CONSTRAINT trainers_fee_ck CHECK (SessionFee > 0)
);

-- Run as GYM_DEVELOPER. Create the members table and generate member IDs.
CREATE SEQUENCE members_seq
    START WITH 1
    INCREMENT BY 1;

CREATE TABLE Members (
    MemberID NUMBER DEFAULT members_seq.NEXTVAL,
    Name     VARCHAR2(100) NOT NULL,
    Phone    VARCHAR2(20) NOT NULL,
    CONSTRAINT members_pk PRIMARY KEY (MemberID),
    CONSTRAINT members_phone_uk UNIQUE (Phone)
);

-- Run as GYM_DEVELOPER. Create the sessions table with automatic session IDs.
CREATE TABLE TrainingSessions (
    SessionID   NUMBER GENERATED ALWAYS AS IDENTITY,
    TrainerID   NUMBER NOT NULL,
    MemberID    NUMBER NOT NULL,
    SessionDate DATE NOT NULL,
    Fee         NUMBER(10,2) NOT NULL,
    Status      VARCHAR2(10) NOT NULL,

    CONSTRAINT sessions_pk PRIMARY KEY (SessionID),
    CONSTRAINT sessions_trainer_fk FOREIGN KEY (TrainerID)
        REFERENCES Trainers (TrainerID),
    CONSTRAINT sessions_member_fk FOREIGN KEY (MemberID)
        REFERENCES Members (MemberID),
    CONSTRAINT sessions_fee_ck CHECK (Fee > 0),
    CONSTRAINT sessions_status_ck
        CHECK (Status IN ('BOOKED', 'COMPLETED', 'CANCELLED'))
);

-- Run as GYM_DEVELOPER. Create the log table for session inserts and updates.
CREATE SEQUENCE sessions_log_seq
    START WITH 1
    INCREMENT BY 1;

CREATE TABLE TrainingSessions_LOG (
    LogID      NUMBER DEFAULT sessions_log_seq.NEXTVAL,
    SessionID  NUMBER NOT NULL,
    ActionType VARCHAR2(6) NOT NULL,
    ActionTime TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,

    CONSTRAINT sessions_log_pk PRIMARY KEY (LogID),
    CONSTRAINT sessions_log_action_ck
        CHECK (ActionType IN ('INSERT', 'UPDATE'))
);


-- 2. Sample trainers and members

-- Run as GYM_DEVELOPER. Add five trainers with varied specialties and fees.
INSERT INTO Trainers (Name, Specialty, SessionFee)
VALUES ('Mona', 'Strength', 250);

INSERT INTO Trainers (Name, Specialty, SessionFee)
VALUES ('Omar', 'Strength', 350);

INSERT INTO Trainers (Name, Specialty, SessionFee)
VALUES ('Sara', 'Yoga', 200);

INSERT INTO Trainers (Name, Specialty, SessionFee)
VALUES ('Nour', 'Yoga', 240);

INSERT INTO Trainers (Name, Specialty, SessionFee)
VALUES ('Karim', 'Cardio', 280);

COMMIT;

-- Run as GYM_DEVELOPER. Add five sample members.
INSERT INTO Members (Name, Phone) VALUES ('Ali', '01000000001');
INSERT INTO Members (Name, Phone) VALUES ('Nada', '01000000002');
INSERT INTO Members (Name, Phone) VALUES ('Youssef', '01000000003');
INSERT INTO Members (Name, Phone) VALUES ('Mariam', '01000000004');
INSERT INTO Members (Name, Phone) VALUES ('Salma', '01000000005');

COMMIT;


