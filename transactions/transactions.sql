-- P1 - Session A / GYM_DEVELOPER: clear old demo work and record the baseline.
ROLLBACK;

SELECT USER AS USERNAME, SYS_CONTEXT('USERENV', 'SID') AS SID
FROM dual;

SELECT SessionID, TrainerID, MemberID,
       TO_CHAR(SessionDate, 'YYYY-MM-DD HH24:MI:SS') AS session_time,
       Fee, Status
FROM TrainingSessions
WHERE SessionID = 1;

SELECT TrainerID, Name, Specialty, SessionFee
FROM Trainers
WHERE TrainerID = 1;

SELECT COUNT(*) AS session_log_count
FROM TrainingSessions_LOG
WHERE SessionID = 1;

-- P2 - Session B / GYM_STAFF: clear old demo work and record its distinct SID.
ROLLBACK;

SELECT USER AS USERNAME, SYS_CONTEXT('USERENV', 'SID') AS SID
FROM dual;

-- Part (i) - Blocking Demonstration

-- I1 - Session A / GYM_DEVELOPER: update Row A and keep its lock.
UPDATE TrainingSessions
SET Fee = Fee + 1
WHERE SessionID = 1;

-- I2 - Session B / GYM_STAFF: attempt to update the SAME Row A.
UPDATE GYM_DEVELOPER.TrainingSessions
SET Fee = Fee + 2
WHERE SessionID = 1;

-- I3 - Session C / GYM_MANAGER: identify the blocker and waiter while B waits.
SELECT USERNAME, SID, SERIAL#, EVENT, BLOCKING_SESSION
FROM V$SESSION
WHERE USERNAME IN ('GYM_DEVELOPER', 'GYM_STAFF')
ORDER BY USERNAME, SID;

-- I4 - Session A / GYM_DEVELOPER: undo its change and release the row lock.
ROLLBACK;

-- I5 - Session B / GYM_STAFF: first wait for I2 to finish (1 row updated).
-- Only after I2 completes, undo B's change and release its lock.
ROLLBACK;

-- I6 - Session A / GYM_DEVELOPER: verify cleanup against the P1 baseline.
SELECT SessionID, TrainerID, MemberID,
       TO_CHAR(SessionDate, 'YYYY-MM-DD HH24:MI:SS') AS session_time,
       Fee, Status
FROM TrainingSessions
WHERE SessionID = 1;

SELECT TrainerID, Name, Specialty, SessionFee
FROM Trainers
WHERE TrainerID = 1;

SELECT COUNT(*) AS session_log_count
FROM TrainingSessions_LOG
WHERE SessionID = 1;

-- Part (j) - Deadlock Demonstration

-- J1 / Step 3.1 - Session A / GYM_DEVELOPER: lock Row A (the session row).
UPDATE TrainingSessions
SET Fee = Fee + 1
WHERE SessionID = 1;

-- J2 / Step 3.2 - Session B / GYM_STAFF: lock Row R (the trainer row).
UPDATE GYM_DEVELOPER.Trainers
SET SessionFee = SessionFee + 1
WHERE TrainerID = 1;

-- J3 / Step 3.3 - Session A / GYM_DEVELOPER: request B's locked Row R.
UPDATE Trainers
SET SessionFee = SessionFee + 2
WHERE TrainerID = 1;

-- J4 / Step 3.4 - Session B / GYM_STAFF: request A's locked Row A.
UPDATE GYM_DEVELOPER.TrainingSessions
SET Fee = Fee + 2
WHERE SessionID = 1;

-- J5 / Step 3.5a - ONLY the session that received ORA-00060 (A OR B).
-- Select this ROLLBACK in that session first, releasing its earlier locks.
ROLLBACK;

-- J6 / Step 3.5b - The OTHER session (B OR A).
-- Wait for its pending UPDATE to complete before executing this ROLLBACK.
ROLLBACK;
-- Both transactions must now be rolled back, regardless of which saw the error.

-- J7 / Step 3.5c - Session A / GYM_DEVELOPER: verify original data and logs.
SELECT SessionID, TrainerID, MemberID,
       TO_CHAR(SessionDate, 'YYYY-MM-DD HH24:MI:SS') AS session_time,
       Fee, Status
FROM TrainingSessions
WHERE SessionID = 1;

SELECT TrainerID, Name, Specialty, SessionFee
FROM Trainers
WHERE TrainerID = 1;

SELECT COUNT(*) AS session_log_count
FROM TrainingSessions_LOG
WHERE SessionID = 1;

-- J8 - Session C / GYM_MANAGER: confirm the demo wait has cleared.
SELECT USERNAME, SID, SERIAL#, EVENT, BLOCKING_SESSION
FROM V$SESSION
WHERE USERNAME IN ('GYM_DEVELOPER', 'GYM_STAFF')
ORDER BY USERNAME, SID;


