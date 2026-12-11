CREATE DATABASE IF NOT EXISTS hospital_db;
USE hospital_db;

CREATE TABLE IF NOT EXISTS payers (
    Id CHAR(36) PRIMARY KEY,
    NAME VARCHAR(100),
    ADDRESS VARCHAR(255),
    CITY VARCHAR(100),
    STATE_HEADQUARTERED CHAR(2),
    ZIP VARCHAR(10),
    PHONE VARCHAR(20)
);

CREATE TABLE IF NOT EXISTS patients (
    Id CHAR(36) PRIMARY KEY,
    BIRTHDATE DATE,
    DEATHDATE DATE,
    PREFIX VARCHAR(10),
    FIRST VARCHAR(100),
    LAST VARCHAR(100),
    SUFFIX VARCHAR(10),
    MAIDEN VARCHAR(100),
    MARITAL CHAR(1),
    RACE VARCHAR(50),
    ETHNICITY VARCHAR(50),
    GENDER CHAR(1),
    BIRTHPLACE VARCHAR(255),
    ADDRESS VARCHAR(255),
    CITY VARCHAR(100),
    STATE VARCHAR(100),
    COUNTY VARCHAR(100),
    ZIP VARCHAR(10),
    LAT DOUBLE,
    LON DOUBLE
);

CREATE TABLE IF NOT EXISTS organizations (
    Id CHAR(36) PRIMARY KEY,
    NAME VARCHAR(255),
    ADDRESS VARCHAR(255),
    CITY VARCHAR(100),
    STATE VARCHAR(100),
    ZIP VARCHAR(10),
    LAT DOUBLE,
    LON DOUBLE
);

CREATE TABLE IF NOT EXISTS encounters (
  Id CHAR(36) PRIMARY KEY,
  `START` DATETIME NOT NULL,
  `STOP` DATETIME NOT NULL,
  PATIENT CHAR(36) NOT NULL,
  ORGANIZATION CHAR(36) NOT NULL,
  PAYER CHAR(36) NOT NULL,
  ENCOUNTERCLASS VARCHAR(50),
  CODE VARCHAR(20),
  DESCRIPTION VARCHAR(255),
  BASE_ENCOUNTER_COST DECIMAL(10,2),
  TOTAL_CLAIM_COST DECIMAL(10,2),
  PAYER_COVERAGE DECIMAL(10,2),
  REASONCODE VARCHAR(20),
  REASONDESCRIPTION VARCHAR(255)
);

CREATE TABLE IF NOT EXISTS procedures (
    `START` DATETIME,
    `STOP` DATETIME,
    PATIENT CHAR(36),
    ENCOUNTER CHAR(36),
    CODE VARCHAR(20),
    DESCRIPTION VARCHAR(255),
    BASE_COST DECIMAL(12,2),
    REASONCODE VARCHAR(20),
    REASONDESCRIPTION VARCHAR(255)
);

show variables like 'secure_file_priv';

LOAD DATA INFILE "C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/patients.csv"
INTO TABLE patients
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(
    Id,
    @Birthdate,
    @Deathdate,
    PREFIX,
    FIRST,
    LAST,
    SUFFIX,
    MAIDEN,
    MARITAL,
    RACE,
    ETHNICITY,
    GENDER,
    BIRTHPLACE,
    ADDRESS,
    CITY,
    STATE,
    COUNTY,
    ZIP,
    LAT,
    LON
)
SET
    BIRTHDATE = NULLIF(@Birthdate, ''),
    DEATHDATE = NULLIF(@Deathdate, '');

LOAD DATA INFILE "C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/encounters.csv"
INTO TABLE encounters
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(
    Id,
    @Start,
    @Stop,
    PATIENT,
    ORGANIZATION,
    PAYER,
    ENCOUNTERCLASS,
    CODE,
    DESCRIPTION,
    BASE_ENCOUNTER_COST,
    TOTAL_CLAIM_COST,
    PAYER_COVERAGE,
    REASONCODE,
    REASONDESCRIPTION
)
SET
    `START` = STR_TO_DATE(
        REPLACE(REPLACE(@Start, 'T', ' '), 'Z', ''),
        '%Y-%m-%d %H:%i:%s'
    ),
    `STOP` = STR_TO_DATE(
        REPLACE(REPLACE(@Stop, 'T', ' '), 'Z', ''),
        '%Y-%m-%d %H:%i:%s'
    );

TRUNCATE TABLE procedures; -- Ran this line because there were missing values in the last 2 cols of the csv file

LOAD DATA INFILE "C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/procedures.csv"
INTO TABLE procedures
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(
    @Start,
    @Stop,
    PATIENT,
    ENCOUNTER,
    CODE,
    DESCRIPTION,
    BASE_COST,
    @ReasonCode,
    @ReasonDescription
)
SET
    `START` = STR_TO_DATE(
        REPLACE(REPLACE(NULLIF(@Start, ''), 'T', ' '), 'Z', ''),
        '%Y-%m-%d %H:%i:%s'
    ),

    `STOP` = STR_TO_DATE(
        REPLACE(REPLACE(NULLIF(@Stop, ''), 'T', ' '), 'Z', ''),
        '%Y-%m-%d %H:%i:%s'
    ),

    REASONCODE = NULLIF(@ReasonCode, ''),

    REASONDESCRIPTION = NULLIF(
        TRIM(TRAILING '\r' FROM @ReasonDescription), ''
    );



SELECT COUNT(*) FROM payers;
SELECT COUNT(*) FROM patients;
SELECT COUNT(*) FROM organizations;
SELECT COUNT(*) FROM encounters;
SELECT COUNT(*) FROM procedures;

desc payers;
desc patients;
desc organizations;
desc encounters;
desc procedures;

-- Adding relationships
ALTER TABLE encounters
    ADD CONSTRAINT fk_enc_patient FOREIGN KEY (PATIENT) REFERENCES patients(Id),
    ADD CONSTRAINT fk_enc_org FOREIGN KEY (ORGANIZATION) REFERENCES organizations(Id),
    ADD CONSTRAINT fk_enc_payer FOREIGN KEY (PAYER) REFERENCES payers(Id);
ALTER TABLE procedures
    ADD CONSTRAINT fk_proc_patient FOREIGN KEY (PATIENT) REFERENCES patients(Id),
    ADD CONSTRAINT fk_proc_encounter FOREIGN KEY (ENCOUNTER) REFERENCES encounters(Id);


-- Check patient references in encounters
SELECT COUNT(*) AS Invalid_Patients
FROM encounters e
LEFT JOIN patients p ON e.PATIENT = p.Id
WHERE p.Id IS NULL;

-- Check organization references in encounters
SELECT COUNT(*) AS Invalid_Organizations
FROM encounters e
LEFT JOIN organizations o ON e.ORGANIZATION = o.Id
WHERE o.Id IS NULL;

-- Check payer references in encounters
SELECT COUNT(*) AS Invalid_Payers
FROM encounters e
LEFT JOIN payers p ON e.PAYER = p.Id
WHERE p.Id IS NULL;

-- Check patient references in procedures
SELECT COUNT(*) AS Invalid_Procedure_Patients
FROM procedures pr
LEFT JOIN patients p ON pr.PATIENT = p.Id
WHERE p.Id IS NULL;

-- Check encounter references in procedures
SELECT COUNT(*) AS Invalid_Procedure_Encounters
FROM procedures pr
LEFT JOIN encounters e ON pr.ENCOUNTER = e.Id
WHERE e.Id IS NULL;

ALTER TABLE procedures
ADD COLUMN Procedure_ID INT AUTO_INCREMENT PRIMARY KEY FIRST;

desc encounters;