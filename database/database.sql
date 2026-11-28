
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


-- 3. Functions

-- Run as GYM_DEVELOPER. Get the average fee for a specialty.
CREATE OR REPLACE FUNCTION AVG_SPECIALTY_FEE (
    p_specialty IN Trainers.Specialty%TYPE
) RETURN NUMBER
IS
    v_avg_fee NUMBER;
BEGIN
    SELECT NVL(AVG(SessionFee), 0)
    INTO v_avg_fee
    FROM Trainers
    WHERE Specialty = p_specialty;

    RETURN v_avg_fee;
END;
/

-- Run as GYM_DEVELOPER. Sum the fees for a member's non-cancelled sessions.
CREATE OR REPLACE FUNCTION TOTAL_MEMBER_FEES (
    p_member_id IN Members.MemberID%TYPE
) RETURN NUMBER
IS
    v_total NUMBER;
BEGIN
    SELECT NVL(SUM(Fee), 0)
    INTO v_total
    FROM TrainingSessions
    WHERE MemberID = p_member_id
      AND Status IN ('BOOKED', 'COMPLETED');

    RETURN v_total;
END;
/

-- Run as GYM_DEVELOPER. Find the trainer with the most non-cancelled sessions.
CREATE OR REPLACE FUNCTION TOP_TRAINER
RETURN VARCHAR2
IS
    v_trainer_name Trainers.Name%TYPE;
BEGIN
    SELECT t.Name
    INTO v_trainer_name
    FROM Trainers t
    JOIN TrainingSessions s ON s.TrainerID = t.TrainerID
    WHERE s.Status IN ('BOOKED', 'COMPLETED')
    GROUP BY t.TrainerID, t.Name
    ORDER BY COUNT(*) DESC, t.TrainerID ASC
    FETCH FIRST 1 ROW ONLY;

    RETURN v_trainer_name;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN NULL;
END;
/


-- 4. Booking procedure

-- Run as GYM_DEVELOPER. Book a session if the trainer's slot is free.
CREATE OR REPLACE PROCEDURE BOOK_SESSION (
    p_trainer_id   IN Trainers.TrainerID%TYPE,
    p_member_id    IN Members.MemberID%TYPE,
    p_session_date IN TrainingSessions.SessionDate%TYPE
)
IS
    v_fee          Trainers.SessionFee%TYPE;
    v_member_count NUMBER;
    v_slot_count   NUMBER;
BEGIN
    IF p_session_date IS NULL THEN
        RAISE_APPLICATION_ERROR(-20002, 'Session date is required.');
    END IF;

    BEGIN
        SELECT SessionFee
        INTO v_fee
        FROM Trainers
        WHERE TrainerID = p_trainer_id
        FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20003, 'Trainer does not exist.');
    END;

    SELECT COUNT(*)
    INTO v_member_count
    FROM Members
    WHERE MemberID = p_member_id;

    IF v_member_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20004, 'Member does not exist.');
    END IF;

    SELECT COUNT(*)
    INTO v_slot_count
    FROM TrainingSessions
    WHERE TrainerID = p_trainer_id
      AND SessionDate = p_session_date
      AND Status IN ('BOOKED', 'COMPLETED');

    IF v_slot_count > 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Trainer already has a session at this time.');
    END IF;

    INSERT INTO TrainingSessions (TrainerID, MemberID, SessionDate, Fee, Status)
    VALUES (p_trainer_id, p_member_id, p_session_date, v_fee, 'BOOKED');
END;
/


-- 5. Views

-- Run as GYM_DEVELOPER. Show each session with the trainer and member names.
CREATE OR REPLACE VIEW V_TrainingSessions_DETAILS AS
SELECT s.SessionID,
       s.TrainerID,
       t.Name AS TrainerName,
       t.Specialty,
       s.MemberID,
       m.Name AS MemberName,
       s.SessionDate,
       s.Fee,
       s.Status
FROM TrainingSessions s
JOIN Trainers t ON t.TrainerID = s.TrainerID
JOIN Members m ON m.MemberID = s.MemberID;

-- Run as GYM_DEVELOPER. Show the session count and total fees per specialty.
CREATE OR REPLACE VIEW V_TrainingSessions_SUMMARY AS
SELECT t.Specialty,
       COUNT(*) AS SessionCount,
       SUM(s.Fee) AS TotalFees
FROM TrainingSessions s
JOIN Trainers t ON t.TrainerID = s.TrainerID
GROUP BY t.Specialty;


-- 6. Session log trigger

-- Run as GYM_DEVELOPER. Log each session insert or update.
CREATE OR REPLACE TRIGGER trg_training_sessions_log
AFTER INSERT OR UPDATE ON TrainingSessions
FOR EACH ROW
BEGIN
    IF INSERTING THEN
        INSERT INTO TrainingSessions_LOG (SessionID, ActionType)
        VALUES (:NEW.SessionID, 'INSERT');
    ELSIF UPDATING THEN
        INSERT INTO TrainingSessions_LOG (SessionID, ActionType)
        VALUES (:NEW.SessionID, 'UPDATE');
    END IF;
END;
/


-- 7. Staff privileges

-- Run as GYM_DEVELOPER. Let staff read the project tables.
GRANT SELECT ON Trainers TO GYM_STAFF WITH GRANT OPTION;
GRANT SELECT ON Members TO GYM_STAFF;
GRANT SELECT ON TrainingSessions TO GYM_STAFF;
GRANT SELECT ON TrainingSessions_LOG TO GYM_STAFF;

-- Run as GYM_DEVELOPER. Let staff add and update sessions and run bookings.
GRANT INSERT, UPDATE ON TrainingSessions TO GYM_STAFF;
GRANT EXECUTE ON BOOK_SESSION TO GYM_STAFF;

-- Run as GYM_DEVELOPER. Allow trainer updates for the Phase 3 demo.
GRANT UPDATE ON Trainers TO GYM_STAFF;


-- 8. Sample training sessions

-- Run as GYM_STAFF. Add and save five sample sessions.
INSERT INTO GYM_DEVELOPER.TrainingSessions
    (TrainerID, MemberID, SessionDate, Fee, Status)
VALUES
    (1, 1, TO_DATE('2026-12-10 17:00', 'YYYY-MM-DD HH24:MI'), 250, 'BOOKED');

INSERT INTO GYM_DEVELOPER.TrainingSessions
    (TrainerID, MemberID, SessionDate, Fee, Status)
VALUES
    (1, 1, TO_DATE('2026-11-20 17:00', 'YYYY-MM-DD HH24:MI'), 250, 'COMPLETED');

INSERT INTO GYM_DEVELOPER.TrainingSessions
    (TrainerID, MemberID, SessionDate, Fee, Status)
VALUES
    (2, 1, TO_DATE('2026-12-11 18:00', 'YYYY-MM-DD HH24:MI'), 350, 'CANCELLED');

INSERT INTO GYM_DEVELOPER.TrainingSessions
    (TrainerID, MemberID, SessionDate, Fee, Status)
VALUES
    (3, 3, TO_DATE('2026-12-12 16:00', 'YYYY-MM-DD HH24:MI'), 200, 'BOOKED');

INSERT INTO GYM_DEVELOPER.TrainingSessions
    (TrainerID, MemberID, SessionDate, Fee, Status)
VALUES
    (4, 4, TO_DATE('2026-11-21 16:00', 'YYYY-MM-DD HH24:MI'), 240, 'COMPLETED');

COMMIT;


-- 9. Check setup and sample sessions

-- Run as GYM_DEVELOPER. Check trainers, members and staff privileges.
SELECT TrainerID, Name, Specialty, SessionFee
FROM Trainers
ORDER BY TrainerID;

SELECT MemberID, Name, Phone
FROM Members
ORDER BY MemberID;

SELECT Table_Name, Privilege, Grantable
FROM USER_TAB_PRIVS_MADE
WHERE Grantee = 'GYM_STAFF'
ORDER BY Table_Name, Privilege;

-- Run as GYM_STAFF. Show the five sessions before the booking tests.
SELECT SessionID, TrainerID, MemberID,
       TO_CHAR(SessionDate, 'YYYY-MM-DD HH24:MI') AS session_time,
       Fee, Status
FROM GYM_DEVELOPER.TrainingSessions
ORDER BY SessionID;


-- 10. Function tests and reports

-- Run as GYM_DEVELOPER. Test the functions before adding the test bookings.
SELECT AVG_SPECIALTY_FEE('Strength') AS strength_avg,
       AVG_SPECIALTY_FEE('Boxing') AS boxing_avg
FROM dual;

SELECT TOTAL_MEMBER_FEES(1) AS total_fees
FROM dual;

SELECT TOP_TRAINER() AS top_trainer
FROM dual;

-- Run as GYM_DEVELOPER. Print the details and status of each session.
SET SERVEROUTPUT ON

DECLARE
    v_status_label VARCHAR2(30);
BEGIN
    FOR session_row IN (
        SELECT t.Name AS trainer_name,
               m.Name AS member_name,
               t.Specialty,
               s.SessionDate,
               s.Fee,
               s.Status
        FROM TrainingSessions s
        JOIN Trainers t ON t.TrainerID = s.TrainerID
        JOIN Members m ON m.MemberID = s.MemberID
        ORDER BY s.SessionDate, s.SessionID
    ) LOOP
        IF session_row.Status = 'BOOKED' THEN
            v_status_label := 'Booked - upcoming session';
        ELSIF session_row.Status = 'COMPLETED' THEN
            v_status_label := 'Completed - session finished';
        ELSE
            v_status_label := 'Cancelled - session cancelled';
        END IF;

        DBMS_OUTPUT.PUT_LINE(
            session_row.trainer_name || ' | ' ||
            session_row.member_name || ' | ' ||
            session_row.Specialty || ' | ' ||
            TO_CHAR(session_row.SessionDate, 'DD/MM/YYYY HH24:MI') || ' | ' ||
            session_row.Fee || ' | ' ||
            v_status_label
        );
    END LOOP;
END;
/

-- Run as GYM_DEVELOPER. Show session counts and total fees for each trainer.
SELECT t.TrainerID,
       t.Name AS trainer_name,
       COUNT(s.SessionID) AS session_count,
       NVL(SUM(s.Fee), 0) AS total_fees
FROM Trainers t
LEFT JOIN TrainingSessions s
    ON s.TrainerID = t.TrainerID
   AND s.Status IN ('BOOKED', 'COMPLETED')
GROUP BY t.TrainerID, t.Name
ORDER BY t.TrainerID;


-- 11. Booking tests

-- Run as GYM_STAFF. Book a free slot and reuse a cancelled slot.
BEGIN
    GYM_DEVELOPER.BOOK_SESSION(
        5, 5, TO_DATE('2026-12-13 15:00', 'YYYY-MM-DD HH24:MI')
    );

    GYM_DEVELOPER.BOOK_SESSION(
        2, 2, TO_DATE('2026-12-11 18:00', 'YYYY-MM-DD HH24:MI')
    );
END;
/

COMMIT;

-- Run as GYM_STAFF. Show the two successful bookings.
SELECT SessionID, TrainerID, MemberID,
       TO_CHAR(SessionDate, 'YYYY-MM-DD HH24:MI') AS session_time,
       Fee, Status
FROM GYM_DEVELOPER.TrainingSessions
WHERE (TrainerID = 5 AND MemberID = 5
       AND SessionDate = TO_DATE('2026-12-13 15:00', 'YYYY-MM-DD HH24:MI'))
   OR (TrainerID = 2 AND MemberID = 2
       AND SessionDate = TO_DATE('2026-12-11 18:00', 'YYYY-MM-DD HH24:MI'))
ORDER BY SessionID;

-- Run each EXEC separately as GYM_STAFF.

-- Occupied slot. Expected: ORA-20001.
EXEC GYM_DEVELOPER.BOOK_SESSION(1, 2, TO_DATE('2026-12-10 17:00', 'YYYY-MM-DD HH24:MI'));

-- Missing date. Expected: ORA-20002.
EXEC GYM_DEVELOPER.BOOK_SESSION(1, 1, NULL);

-- Missing trainer. Expected: ORA-20003.
EXEC GYM_DEVELOPER.BOOK_SESSION(-1, 1, DATE '2026-12-14');

-- Missing member. Expected: ORA-20004.
EXEC GYM_DEVELOPER.BOOK_SESSION(1, -1, DATE '2026-12-14');


-- 12. View results

-- Run as GYM_DEVELOPER. Show session details and totals by specialty.
SELECT * FROM V_TrainingSessions_DETAILS;

SELECT * FROM V_TrainingSessions_SUMMARY;


-- 13. Trigger test

-- Run as GYM_STAFF. Cancel the test booking and show its log entries.
UPDATE GYM_DEVELOPER.TrainingSessions
SET Status = 'CANCELLED'
WHERE SessionID = 6
  AND Status = 'BOOKED';

COMMIT;

SELECT LogID, SessionID, ActionType, ActionTime
FROM GYM_DEVELOPER.TrainingSessions_LOG
WHERE SessionID = 6
ORDER BY LogID;