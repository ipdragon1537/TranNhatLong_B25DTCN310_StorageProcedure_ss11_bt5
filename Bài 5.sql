DELIMITER $$
CREATE PROCEDURE sp_FindAvailableBed(
    IN p_dept_id INT,
    OUT p_bed_id INT
)
BEGIN
    SELECT bed_id
    INTO p_bed_id
    FROM beds
    WHERE dept_id = p_dept_id
      AND status = 'EMPTY'
    LIMIT 1;
END $$
DELIMITER $$
CREATE PROCEDURE sp_Master_TransferPatient_SafeNoSignal(
    IN p_patient_id INT,
    IN p_new_dept_id INT
)
BEGIN
    DECLARE v_status VARCHAR(50);
    DECLARE v_old_bed INT;
    DECLARE v_new_bed INT;
    DECLARE v_error VARCHAR(255) DEFAULT NULL;
    IF NOT EXISTS (
        SELECT 1 FROM patient_records WHERE patient_id = p_patient_id
    ) THEN
        SET v_error = 'Error: Patient does not exist';
    END IF;
    IF v_error IS NULL THEN
        SELECT status, bed_id
        INTO v_status, v_old_bed
        FROM patient_records
        WHERE patient_id = p_patient_id;
    END IF;
    IF v_error IS NULL AND v_status = 'COMPLETED' THEN
        SET v_error = 'Error: Patient already discharged';
    END IF;
    IF v_error IS NULL THEN
        CALL sp_FindAvailableBed(p_new_dept_id, v_new_bed);
    END IF;
    IF v_error IS NULL AND v_new_bed IS NULL THEN
        SET v_error = CONCAT('Rejected: Department ', p_new_dept_id, ' has no available bed');
    END IF;
    IF v_error IS NULL THEN
        UPDATE beds
        SET status = 'OCCUPIED'
        WHERE bed_id = v_new_bed;
        UPDATE beds
        SET status = 'EMPTY'
        WHERE bed_id = v_old_bed;
        UPDATE patient_records
        SET dept_id = p_new_dept_id,
            bed_id = v_new_bed
        WHERE patient_id = p_patient_id;
        SELECT 'SUCCESS' AS message;
    ELSE
        SELECT v_error AS error_message;
    END IF;
END $$
CALL sp_Master_TransferPatient(1, 2);
CALL sp_Master_TransferPatient(1, 99);
CALL sp_Master_TransferPatient(2, 1);
CALL sp_Master_TransferPatient(1, 999);