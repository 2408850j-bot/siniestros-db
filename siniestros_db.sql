-- =====================================================================
-- SINIESTROS DB
-- Sistema de Análisis de Siniestros y Probabilidades en Aseguradoras
-- Administración y Manejo de Bases de Datos - Trabajo Final
-- Alumna: Mya Camila Esquivel Villanueva
-- Docente: Victor Bejar Tinoco
-- Motor: MySQL / MariaDB
-- =====================================================================

CREATE DATABASE IF NOT EXISTS SINIESTROS_DB;
USE SINIESTROS_DB;

-- =====================================================================
-- SECCIÓN 1: LIMPIEZA PREVIA
-- Se eliminan las tablas en orden inverso a sus dependencias:
-- primero las tablas hijas (con llaves foráneas) y al final las padres.
-- =====================================================================
DROP TABLE IF EXISTS PAGOS;
DROP TABLE IF EXISTS SINIESTROS;
DROP TABLE IF EXISTS EVALUACIONES_RIESGO;
DROP TABLE IF EXISTS POLIZAS;
DROP TABLE IF EXISTS ASEGURADOS;

-- =====================================================================
-- SECCIÓN 2: CREACIÓN DE TABLAS (IMPLEMENTACIÓN FÍSICA)
-- =====================================================================

-- Tabla: ASEGURADOS
-- Catálogo de clientes de la aseguradora. Es la tabla padre principal:
-- de ella dependen las pólizas y las evaluaciones de riesgo.
CREATE TABLE ASEGURADOS (
    asegurado_id      INT AUTO_INCREMENT PRIMARY KEY,
    nombre            VARCHAR(80)  NOT NULL,
    apellido_paterno  VARCHAR(50)  NOT NULL,
    apellido_materno  VARCHAR(50),
    fecha_nacimiento  DATE         NOT NULL,
    sexo              ENUM('F','M') NOT NULL,
    estado_civil      ENUM('SOLTERO','CASADO','DIVORCIADO','VIUDO') DEFAULT 'SOLTERO',
    ocupacion         VARCHAR(60),
    ciudad            VARCHAR(60),
    estado            VARCHAR(60),
    correo            VARCHAR(100) UNIQUE,
    telefono          VARCHAR(15),
    fecha_registro    DATE         NOT NULL,
    CONSTRAINT chk_aseg_fecha_nac CHECK (fecha_nacimiento < fecha_registro)
) COMMENT = 'Catálogo de asegurados (clientes) de la compañía';

-- Tabla: POLIZAS
-- Contratos de seguro contratados por los asegurados.
-- Un asegurado puede tener muchas pólizas (relación 1:N).
CREATE TABLE POLIZAS (
    poliza_id      INT AUTO_INCREMENT PRIMARY KEY,
    numero_poliza  VARCHAR(20) NOT NULL UNIQUE,
    asegurado_id   INT NOT NULL,
    ramo           ENUM('VIDA','AUTO','SALUD','HOGAR','GASTOS_MEDICOS') NOT NULL,
    fecha_inicio   DATE NOT NULL,
    fecha_fin      DATE NOT NULL,
    suma_asegurada DECIMAL(14,2) NOT NULL,
    prima_anual    DECIMAL(12,2) NOT NULL,
    deducible      DECIMAL(12,2) NOT NULL DEFAULT 0,
    estado         ENUM('VIGENTE','VENCIDA','CANCELADA') NOT NULL DEFAULT 'VIGENTE',
    FOREIGN KEY (asegurado_id) REFERENCES ASEGURADOS(asegurado_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_pol_fechas   CHECK (fecha_fin > fecha_inicio),
    CONSTRAINT chk_pol_suma     CHECK (suma_asegurada > 0),
    CONSTRAINT chk_pol_prima    CHECK (prima_anual > 0),
    CONSTRAINT chk_pol_deducible CHECK (deducible >= 0)
) COMMENT = 'Pólizas de seguro por ramo contratadas por los asegurados';

-- Tabla: SINIESTROS
-- Eventos reportados por los asegurados contra una póliza.
-- Una póliza puede tener muchos siniestros (relación 1:N).
CREATE TABLE SINIESTROS (
    siniestro_id     INT AUTO_INCREMENT PRIMARY KEY,
    numero_siniestro VARCHAR(20) NOT NULL UNIQUE,
    poliza_id        INT NOT NULL,
    fecha_siniestro  DATE NOT NULL,
    fecha_reporte    DATE NOT NULL,
    causa            ENUM('ACCIDENTE','ENFERMEDAD','ROBO','INCENDIO',
                          'MUERTE_NATURAL','DESASTRE_NATURAL','OTRO') NOT NULL,
    descripcion      VARCHAR(255),
    monto_reclamado  DECIMAL(14,2) NOT NULL,
    monto_aprobado   DECIMAL(14,2) NULL,
    estado           ENUM('REPORTADO','EN_EVALUACION','APROBADO','RECHAZADO','PAGADO')
                     NOT NULL DEFAULT 'REPORTADO',
    FOREIGN KEY (poliza_id) REFERENCES POLIZAS(poliza_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_sin_fechas   CHECK (fecha_reporte >= fecha_siniestro),
    CONSTRAINT chk_sin_reclamado CHECK (monto_reclamado > 0),
    CONSTRAINT chk_sin_aprobado CHECK (monto_aprobado IS NULL OR monto_aprobado >= 0)
) COMMENT = 'Siniestros reportados contra las pólizas';

-- Tabla: PAGOS
-- Pagos (indemnizaciones) realizados por cada siniestro aprobado.
-- Un siniestro puede pagarse en varias exhibiciones (relación 1:N).
CREATE TABLE PAGOS (
    pago_id     INT AUTO_INCREMENT PRIMARY KEY,
    siniestro_id INT NOT NULL,
    fecha_pago  DATE NOT NULL,
    monto_pago  DECIMAL(14,2) NOT NULL,
    metodo_pago ENUM('TRANSFERENCIA','CHEQUE','DEPOSITO') NOT NULL DEFAULT 'TRANSFERENCIA',
    FOREIGN KEY (siniestro_id) REFERENCES SINIESTROS(siniestro_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_pago_monto CHECK (monto_pago > 0)
) COMMENT = 'Pagos de indemnización por siniestro';

-- Tabla: EVALUACIONES_RIESGO
-- Evaluación actuarial del perfil de riesgo de cada asegurado.
-- Un asegurado puede tener muchas evaluaciones en el tiempo (relación 1:N).
CREATE TABLE EVALUACIONES_RIESGO (
    evaluacion_id                INT AUTO_INCREMENT PRIMARY KEY,
    asegurado_id                 INT NOT NULL,
    fecha_evaluacion             DATE NOT NULL,
    puntaje_riesgo               DECIMAL(5,2) NOT NULL,
    nivel_riesgo                 ENUM('BAJO','MEDIO','ALTO','MUY_ALTO') NOT NULL,
    probabilidad_siniestro_anual DECIMAL(5,4) NOT NULL,
    factores_riesgo              VARCHAR(255),
    FOREIGN KEY (asegurado_id) REFERENCES ASEGURADOS(asegurado_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_eval_puntaje CHECK (puntaje_riesgo BETWEEN 0 AND 100),
    CONSTRAINT chk_eval_prob    CHECK (probabilidad_siniestro_anual BETWEEN 0 AND 1)
) COMMENT = 'Evaluaciones actuariales de riesgo por asegurado';

-- =====================================================================
-- SECCIÓN 3: INSERCIÓN DE DATOS DE PRUEBA
-- =====================================================================

INSERT INTO ASEGURADOS (nombre, apellido_paterno, apellido_materno, fecha_nacimiento,
    sexo, estado_civil, ocupacion, ciudad, estado, correo, telefono, fecha_registro) VALUES
('Juan Carlos', 'Hernández', 'Ruiz',  '1985-03-14', 'M', 'CASADO',    'Ingeniero',    'Morelia',   'Michoacán', 'jchernandez@mail.com', '4431112233', '2022-01-15'),
('María Fernanda', 'López', 'García', '1990-07-22', 'F', 'SOLTERO',   'Médica',       'Morelia',   'Michoacán', 'mflopez@mail.com',     '4432223344', '2022-02-10'),
('Roberto', 'Martínez', 'Sosa',       '1978-11-05', 'M', 'CASADO',    'Comerciante',  'Uruapan',   'Michoacán', 'rmartinez@mail.com',   '4523334455', '2021-06-20'),
('Ana Paula', 'González', 'Mendoza',  '1995-01-30', 'F', 'SOLTERO',   'Diseñadora',   'Zamora',    'Michoacán', 'apgonzalez@mail.com',  '3514445566', '2023-03-05'),
('Luis Miguel', 'Torres', 'Vargas',   '1982-09-18', 'M', 'DIVORCIADO','Transportista','Uruapan',   'Michoacán', 'lmtorres@mail.com',    '4525556677', '2021-09-12'),
('Carmen', 'Ramírez', 'Ortiz',        '1969-05-27', 'F', 'VIUDO',     'Jubilada',     'Pátzcuaro', 'Michoacán', 'cramirez@mail.com',    '4346667788', '2020-11-08'),
('Diego', 'Fernández', 'Luna',        '1998-12-02', 'M', 'SOLTERO',   'Programador',  'Morelia',   'Michoacán', 'dfernandez@mail.com',  '4437778899', '2023-07-19'),
('Valeria', 'Castillo', 'Ríos',       '1988-04-11', 'F', 'CASADO',    'Arquitecta',   'Morelia',   'Michoacán', 'vcastillo@mail.com',   '4438889900', '2022-05-25'),
('Jorge Alberto', 'Morales', 'Peña',  '1975-08-23', 'M', 'CASADO',    'Agricultor',   'Uruapan',   'Michoacán', 'jamorales@mail.com',   '4529990011', '2021-04-17'),
('Sofía', 'Navarro', 'Campos',        '2000-02-14', 'F', 'SOLTERO',   'Estudiante',   'Zamora',    'Michoacán', 'snavarro@mail.com',    '3510001122', '2024-01-09');

INSERT INTO POLIZAS (numero_poliza, asegurado_id, ramo, fecha_inicio, fecha_fin,
    suma_asegurada, prima_anual, deducible, estado) VALUES
('POL-2023-001', 1, 'AUTO',           '2023-01-20', '2024-01-20',  350000.00, 12500.00, 5000.00, 'VENCIDA'),
('POL-2024-002', 1, 'AUTO',           '2024-01-21', '2025-01-21',  380000.00, 13200.00, 5000.00, 'VIGENTE'),
('POL-2023-003', 2, 'SALUD',          '2023-03-01', '2024-03-01',  500000.00, 18900.00, 3000.00, 'VENCIDA'),
('POL-2024-004', 2, 'GASTOS_MEDICOS', '2024-03-02', '2025-03-02', 1000000.00, 24500.00, 8000.00, 'VIGENTE'),
('POL-2022-005', 3, 'HOGAR',          '2022-07-01', '2023-07-01',  800000.00,  6800.00, 4000.00, 'VENCIDA'),
('POL-2023-006', 3, 'HOGAR',          '2023-07-02', '2024-07-02',  850000.00,  7200.00, 4000.00, 'VENCIDA'),
('POL-2024-007', 4, 'AUTO',           '2024-02-10', '2025-02-10',  290000.00, 11800.00, 4500.00, 'VIGENTE'),
('POL-2022-008', 5, 'AUTO',           '2022-10-01', '2023-10-01',  420000.00, 15600.00, 6000.00, 'VENCIDA'),
('POL-2023-009', 5, 'AUTO',           '2023-10-02', '2024-10-02',  420000.00, 16100.00, 6000.00, 'VENCIDA'),
('POL-2021-010', 6, 'VIDA',           '2021-12-01', '2026-12-01',  750000.00, 21400.00,    0.00, 'VIGENTE'),
('POL-2023-011', 7, 'SALUD',          '2023-08-15', '2024-08-15',  400000.00, 15200.00, 2500.00, 'VENCIDA'),
('POL-2024-012', 8, 'HOGAR',          '2024-06-01', '2025-06-01',  950000.00,  7900.00, 5000.00, 'VIGENTE'),
('POL-2024-013', 9, 'AUTO',           '2024-05-05', '2025-05-05',  310000.00, 12900.00, 5000.00, 'VIGENTE'),
('POL-2024-014', 10,'GASTOS_MEDICOS', '2024-02-01', '2025-02-01',  600000.00, 19800.00, 6000.00, 'VIGENTE');

INSERT INTO SINIESTROS (numero_siniestro, poliza_id, fecha_siniestro, fecha_reporte,
    causa, descripcion, monto_reclamado, monto_aprobado, estado) VALUES
('SIN-2023-001', 1,  '2023-05-11', '2023-05-12', 'ACCIDENTE',        'Choque por alcance en avenida principal',        45000.00,  41000.00, 'PAGADO'),
('SIN-2023-002', 1,  '2023-09-28', '2023-09-30', 'ROBO',             'Robo de autopartes (espejos y rines)',           18000.00,  15000.00, 'PAGADO'),
('SIN-2024-003', 2,  '2024-06-15', '2024-06-16', 'ACCIDENTE',        'Colisión múltiple en carretera',                120000.00, 108000.00, 'PAGADO'),
('SIN-2023-004', 3,  '2023-08-20', '2023-08-25', 'ENFERMEDAD',       'Hospitalización por apendicitis',                68000.00,  62000.00, 'PAGADO'),
('SIN-2024-005', 4,  '2024-07-09', '2024-07-10', 'ENFERMEDAD',       'Cirugía de rodilla programada',                  95000.00,  87000.00, 'PAGADO'),
('SIN-2024-006', 4,  '2024-10-02', '2024-10-05', 'ACCIDENTE',        'Fractura de muñeca por caída',                   32000.00,  29500.00, 'APROBADO'),
('SIN-2023-007', 6,  '2023-11-14', '2023-11-15', 'INCENDIO',         'Incendio en cocina por corto circuito',         210000.00, 196000.00, 'PAGADO'),
('SIN-2024-008', 7,  '2024-08-21', '2024-08-21', 'ROBO',             'Robo total del vehículo',                       290000.00, 275000.00, 'PAGADO'),
('SIN-2023-009', 8,  '2023-03-17', '2023-03-19', 'ACCIDENTE',        'Choque contra objeto fijo',                     56000.00,      NULL, 'RECHAZADO'),
('SIN-2023-010', 9,  '2023-12-24', '2023-12-26', 'ACCIDENTE',        'Accidente en carretera por lluvia',              78000.00,  71500.00, 'PAGADO'),
('SIN-2024-011', 9,  '2024-05-30', '2024-06-01', 'OTRO',             'Daños a terceros por maniobra',                  24000.00,  21000.00, 'PAGADO'),
('SIN-2024-012', 12, '2024-09-12', '2024-09-13', 'DESASTRE_NATURAL', 'Inundación por lluvias intensas',               135000.00, 121000.00, 'PAGADO'),
('SIN-2024-013', 13, '2024-08-05', '2024-08-07', 'ACCIDENTE',        'Choque en crucero con semáforo',                 64000.00,  58000.00, 'APROBADO'),
('SIN-2024-014', 14, '2024-06-18', '2024-06-20', 'ENFERMEDAD',       'Tratamiento de neumonía, hospitalización',       54000.00,  49800.00, 'PAGADO'),
('SIN-2024-015', 11, '2024-04-11', '2024-04-15', 'ENFERMEDAD',       'Estudios y tratamiento ambulatorio',             21000.00,      NULL, 'EN_EVALUACION'),
('SIN-2024-016', 2,  '2024-11-19', '2024-11-20', 'OTRO',             'Cristalazo, rotura de parabrisas',                6500.00,      NULL, 'REPORTADO');

INSERT INTO PAGOS (siniestro_id, fecha_pago, monto_pago, metodo_pago) VALUES
(1,  '2023-06-02',  41000.00, 'TRANSFERENCIA'),
(2,  '2023-10-20',  15000.00, 'TRANSFERENCIA'),
(3,  '2024-07-15',  60000.00, 'TRANSFERENCIA'),
(3,  '2024-08-15',  48000.00, 'TRANSFERENCIA'),
(4,  '2023-09-18',  62000.00, 'TRANSFERENCIA'),
(5,  '2024-08-06',  87000.00, 'TRANSFERENCIA'),
(7,  '2023-12-20', 196000.00, 'CHEQUE'),
(8,  '2024-09-25', 275000.00, 'TRANSFERENCIA'),
(10, '2024-01-29',  71500.00, 'TRANSFERENCIA'),
(11, '2024-06-28',  21000.00, 'DEPOSITO'),
(12, '2024-10-21', 121000.00, 'TRANSFERENCIA'),
(14, '2024-07-22',  49800.00, 'TRANSFERENCIA');

INSERT INTO EVALUACIONES_RIESGO (asegurado_id, fecha_evaluacion, puntaje_riesgo,
    nivel_riesgo, probabilidad_siniestro_anual, factores_riesgo) VALUES
(1,  '2024-01-10', 62.50, 'MEDIO',   0.1850, 'Dos siniestros de auto en un año'),
(2,  '2024-03-10', 38.00, 'BAJO',    0.0920, 'Sin antecedentes relevantes'),
(3,  '2023-07-05', 71.25, 'ALTO',    0.2410, 'Vivienda en zona con historial de incendios'),
(4,  '2024-02-12', 44.75, 'MEDIO',   0.1180, 'Primer año como asegurada'),
(5,  '2023-10-05', 84.50, 'MUY_ALTO',0.3275, 'Transportista, alta exposición en carretera'),
(6,  '2024-01-15', 55.00, 'MEDIO',   0.1540, 'Edad mayor de 55 años'),
(7,  '2023-08-20', 29.50, 'BAJO',    0.0710, 'Joven, sin siniestros previos'),
(8,  '2024-06-05', 41.00, 'BAJO',    0.1050, 'Vivienda con alarma y protecciones'),
(9,  '2024-05-08', 66.80, 'ALTO',    0.2130, 'Uso agrícola del vehículo, caminos rurales'),
(10, '2024-02-05', 22.35, 'BAJO',    0.0580, 'Estudiante, bajo uso del seguro');

-- =====================================================================
-- SECCIÓN 4: CONSULTAS DE ANÁLISIS (DML) — 16 CONSULTAS
-- =====================================================================

-- CONSULTA 1: Siniestros por ramo
-- Objetivo: conocer cuántos siniestros concentra cada ramo y el monto
-- total reclamado, para identificar los ramos de mayor riesgo.
SELECT p.ramo,
       COUNT(*) AS total_siniestros,
       SUM(s.monto_reclamado) AS total_reclamado
FROM SINIESTROS s
JOIN POLIZAS p ON s.poliza_id = p.poliza_id
GROUP BY p.ramo
ORDER BY total_siniestros DESC;

-- CONSULTA 2: Probabilidad empírica (frecuencia) de siniestro por ramo
-- Objetivo: estimar la probabilidad de que una póliza presente al menos
-- un siniestro, como pólizas con siniestro / total de pólizas del ramo.
SELECT p.ramo,
       COUNT(DISTINCT p.poliza_id) AS total_polizas,
       COUNT(DISTINCT s.poliza_id) AS polizas_con_siniestro,
       ROUND(COUNT(DISTINCT s.poliza_id) / COUNT(DISTINCT p.poliza_id), 4)
           AS probabilidad_empirica
FROM POLIZAS p
LEFT JOIN SINIESTROS s ON s.poliza_id = p.poliza_id
GROUP BY p.ramo
ORDER BY probabilidad_empirica DESC;

-- CONSULTA 3: Índice de siniestralidad por ramo
-- Objetivo: medir qué porcentaje de las primas cobradas se pagó en
-- indemnizaciones (total pagado / total de primas * 100). Es el
-- indicador central de rentabilidad de una aseguradora.
-- Nota técnica: las primas y los pagos se calculan en subconsultas
-- separadas para no duplicar montos al unir las tablas (una póliza con
-- varios siniestros y pagos aparecería repetida en un JOIN directo).
SELECT r.ramo,
       r.total_primas,
       IFNULL(pg.total_pagado, 0) AS total_pagado,
       ROUND(IFNULL(pg.total_pagado, 0) / r.total_primas * 100, 2)
           AS indice_siniestralidad_pct
FROM (SELECT ramo, SUM(prima_anual) AS total_primas
      FROM POLIZAS GROUP BY ramo) r
LEFT JOIN (SELECT p2.ramo, SUM(pg2.monto_pago) AS total_pagado
           FROM PAGOS pg2
           JOIN SINIESTROS s2 ON pg2.siniestro_id = s2.siniestro_id
           JOIN POLIZAS p2    ON s2.poliza_id = p2.poliza_id
           GROUP BY p2.ramo) pg ON pg.ramo = r.ramo
ORDER BY indice_siniestralidad_pct DESC;

-- CONSULTA 4: Severidad promedio por causa
-- Objetivo: calcular el costo promedio (severidad) de los siniestros
-- según su causa, para distinguir causas frecuentes de causas costosas.
SELECT causa,
       COUNT(*) AS total,
       ROUND(AVG(monto_reclamado), 2) AS severidad_promedio,
       MAX(monto_reclamado) AS monto_maximo
FROM SINIESTROS
GROUP BY causa
ORDER BY severidad_promedio DESC;

-- CONSULTA 5: Tasa de aprobación y rechazo por ramo
-- Objetivo: saber qué proporción de los siniestros se aprueba, se
-- rechaza o se paga en cada ramo.
SELECT p.ramo,
       COUNT(*) AS total,
       SUM(s.estado = 'APROBADO')  AS aprobados,
       SUM(s.estado = 'PAGADO')    AS pagados,
       SUM(s.estado = 'RECHAZADO') AS rechazados,
       ROUND(SUM(s.estado IN ('APROBADO','PAGADO')) / COUNT(*) * 100, 2)
           AS tasa_aprobacion_pct
FROM SINIESTROS s
JOIN POLIZAS p ON s.poliza_id = p.poliza_id
GROUP BY p.ramo
ORDER BY tasa_aprobacion_pct DESC;

-- CONSULTA 6: Asegurados con más siniestros
-- Objetivo: identificar a los clientes con mayor frecuencia de
-- siniestros (posibles perfiles de alto riesgo).
SELECT a.asegurado_id,
       CONCAT(a.nombre, ' ', a.apellido_paterno) AS asegurado,
       COUNT(*) AS total_siniestros,
       SUM(s.monto_reclamado) AS total_reclamado
FROM SINIESTROS s
JOIN POLIZAS p   ON s.poliza_id = p.poliza_id
JOIN ASEGURADOS a ON p.asegurado_id = a.asegurado_id
GROUP BY a.asegurado_id, a.nombre, a.apellido_paterno
ORDER BY total_siniestros DESC, total_reclamado DESC;

-- CONSULTA 7: Siniestros por año y mes
-- Objetivo: observar la tendencia temporal de los siniestros para
-- detectar estacionalidad (por ejemplo, temporada de lluvias).
SELECT YEAR(fecha_siniestro)  AS anio,
       MONTH(fecha_siniestro) AS mes,
       COUNT(*) AS total_siniestros,
       SUM(monto_reclamado) AS total_reclamado
FROM SINIESTROS
GROUP BY YEAR(fecha_siniestro), MONTH(fecha_siniestro)
ORDER BY anio, mes;

-- CONSULTA 8: Monto reclamado contra monto aprobado
-- Objetivo: medir la brecha entre lo que el cliente reclama y lo que
-- la aseguradora aprueba, por ramo (efecto del deducible y ajustes).
SELECT p.ramo,
       SUM(s.monto_reclamado) AS total_reclamado,
       SUM(s.monto_aprobado)  AS total_aprobado,
       ROUND(SUM(s.monto_aprobado) / SUM(s.monto_reclamado) * 100, 2)
           AS porcentaje_aprobado
FROM SINIESTROS s
JOIN POLIZAS p ON s.poliza_id = p.poliza_id
WHERE s.monto_aprobado IS NOT NULL
GROUP BY p.ramo
ORDER BY porcentaje_aprobado DESC;

-- CONSULTA 9: Pólizas vigentes sin siniestros
-- Objetivo: listar los clientes "buenos" que mantienen su póliza
-- vigente sin haber reportado siniestros (candidatos a descuento).
SELECT p.numero_poliza,
       CONCAT(a.nombre, ' ', a.apellido_paterno) AS asegurado,
       p.ramo,
       p.prima_anual
FROM POLIZAS p
JOIN ASEGURADOS a ON p.asegurado_id = a.asegurado_id
LEFT JOIN SINIESTROS s ON s.poliza_id = p.poliza_id
WHERE p.estado = 'VIGENTE' AND s.siniestro_id IS NULL
ORDER BY p.prima_anual DESC;

-- CONSULTA 10: Siniestros por nivel de riesgo del asegurado
-- Objetivo: validar si la evaluación de riesgo predice bien: los
-- niveles altos deberían concentrar más siniestros y montos mayores.
SELECT er.nivel_riesgo,
       COUNT(DISTINCT er.asegurado_id) AS asegurados,
       COUNT(s.siniestro_id) AS total_siniestros,
       ROUND(AVG(er.probabilidad_siniestro_anual), 4) AS prob_promedio_estimada
FROM EVALUACIONES_RIESGO er
LEFT JOIN POLIZAS p   ON p.asegurado_id = er.asegurado_id
LEFT JOIN SINIESTROS s ON s.poliza_id = p.poliza_id
GROUP BY er.nivel_riesgo
ORDER BY FIELD(er.nivel_riesgo, 'BAJO','MEDIO','ALTO','MUY_ALTO');

-- CONSULTA 11: Frecuencia de siniestros por grupo de edad
-- Objetivo: analizar si la edad del asegurado al momento del siniestro
-- se relaciona con la frecuencia de siniestros (análisis actuarial).
SELECT CASE
           WHEN TIMESTAMPDIFF(YEAR, a.fecha_nacimiento, s.fecha_siniestro) < 30 THEN 'Menor de 30'
           WHEN TIMESTAMPDIFF(YEAR, a.fecha_nacimiento, s.fecha_siniestro) < 45 THEN '30 a 44'
           WHEN TIMESTAMPDIFF(YEAR, a.fecha_nacimiento, s.fecha_siniestro) < 60 THEN '45 a 59'
           ELSE '60 o más'
       END AS grupo_edad,
       COUNT(*) AS total_siniestros,
       ROUND(AVG(s.monto_reclamado), 2) AS monto_promedio
FROM SINIESTROS s
JOIN POLIZAS p   ON s.poliza_id = p.poliza_id
JOIN ASEGURADOS a ON p.asegurado_id = a.asegurado_id
GROUP BY grupo_edad
ORDER BY total_siniestros DESC;

-- CONSULTA 12: Pagos realizados por año y método de pago
-- Objetivo: resumir el flujo de indemnizaciones pagadas por año.
SELECT YEAR(fecha_pago) AS anio,
       metodo_pago,
       COUNT(*) AS total_pagos,
       SUM(monto_pago) AS total_pagado
FROM PAGOS
GROUP BY YEAR(fecha_pago), metodo_pago
ORDER BY anio, total_pagado DESC;

-- CONSULTA 13: Los 5 siniestros más costosos
-- Objetivo: identificar los siniestros individuales de mayor impacto
-- económico para la compañía.
SELECT s.numero_siniestro,
       p.ramo,
       CONCAT(a.nombre, ' ', a.apellido_paterno) AS asegurado,
       s.causa,
       s.monto_reclamado,
       s.estado
FROM SINIESTROS s
JOIN POLIZAS p   ON s.poliza_id = p.poliza_id
JOIN ASEGURADOS a ON p.asegurado_id = a.asegurado_id
ORDER BY s.monto_reclamado DESC
LIMIT 5;

-- CONSULTA 14: Siniestros por ciudad del asegurado
-- Objetivo: detectar zonas geográficas con mayor siniestralidad.
SELECT a.ciudad,
       COUNT(*) AS total_siniestros,
       SUM(s.monto_reclamado) AS total_reclamado,
       ROUND(AVG(s.monto_reclamado), 2) AS monto_promedio
FROM SINIESTROS s
JOIN POLIZAS p   ON s.poliza_id = p.poliza_id
JOIN ASEGURADOS a ON p.asegurado_id = a.asegurado_id
GROUP BY a.ciudad
ORDER BY total_siniestros DESC;

-- CONSULTA 15: Primas contra pagos por año de inicio de póliza
-- Objetivo: comparar, por cohorte de pólizas, cuánto se cobró en
-- primas frente a cuánto se pagó en indemnizaciones. Las primas se
-- suman sin JOIN para no duplicarlas por cada siniestro o pago.
SELECT r.anio_inicio,
       r.polizas,
       r.total_primas,
       IFNULL(pg.total_pagado, 0) AS total_pagado
FROM (SELECT YEAR(fecha_inicio) AS anio_inicio,
             COUNT(*) AS polizas,
             SUM(prima_anual) AS total_primas
      FROM POLIZAS GROUP BY YEAR(fecha_inicio)) r
LEFT JOIN (SELECT YEAR(p2.fecha_inicio) AS anio_inicio,
                  SUM(pg2.monto_pago) AS total_pagado
           FROM PAGOS pg2
           JOIN SINIESTROS s2 ON pg2.siniestro_id = s2.siniestro_id
           JOIN POLIZAS p2    ON s2.poliza_id = p2.poliza_id
           GROUP BY YEAR(p2.fecha_inicio)) pg ON pg.anio_inicio = r.anio_inicio
ORDER BY r.anio_inicio;

-- CONSULTA 16: Tablero general del sistema (dashboard)
-- Objetivo: resumen ejecutivo con los indicadores globales de la
-- aseguradora en una sola fila.
SELECT (SELECT COUNT(*) FROM ASEGURADOS) AS total_asegurados,
       (SELECT COUNT(*) FROM POLIZAS WHERE estado = 'VIGENTE') AS polizas_vigentes,
       (SELECT COUNT(*) FROM SINIESTROS) AS total_siniestros,
       (SELECT SUM(prima_anual) FROM POLIZAS) AS primas_totales,
       (SELECT SUM(monto_pago) FROM PAGOS) AS total_pagado,
       (SELECT ROUND(SUM(monto_pago) /
              (SELECT SUM(prima_anual) FROM POLIZAS) * 100, 2)
        FROM PAGOS) AS siniestralidad_global_pct,
       (SELECT ROUND(AVG(monto_reclamado), 2) FROM SINIESTROS) AS ticket_promedio;

-- =====================================================================
-- SECCIÓN 5: OPTIMIZACIÓN (ÍNDICES Y VISTAS)
-- =====================================================================

-- Índices adicionales: aceleran los JOIN y los filtros más frecuentes
-- (por póliza, por asegurado y por fechas de siniestro y pago).
CREATE INDEX idx_siniestros_poliza      ON SINIESTROS(poliza_id);
CREATE INDEX idx_siniestros_fecha       ON SINIESTROS(fecha_siniestro);
CREATE INDEX idx_polizas_asegurado      ON POLIZAS(asegurado_id);
CREATE INDEX idx_pagos_siniestro        ON PAGOS(siniestro_id);
CREATE INDEX idx_eval_asegurado_fecha   ON EVALUACIONES_RIESGO(asegurado_id, fecha_evaluacion);

-- Vista: siniestralidad por ramo (consulta 3 convertida en vista).
-- Las primas se toman de una subconsulta sin JOIN para no duplicarlas.
CREATE OR REPLACE VIEW VW_SINIESTRALIDAD_RAMO AS
SELECT r.ramo,
       r.total_polizas,
       r.total_primas,
       (SELECT COUNT(*)
        FROM SINIESTROS s
        JOIN POLIZAS p2 ON s.poliza_id = p2.poliza_id
        WHERE p2.ramo = r.ramo) AS total_siniestros,
       IFNULL(pg.total_pagado, 0) AS total_pagado,
       ROUND(IFNULL(pg.total_pagado, 0) / r.total_primas * 100, 2)
           AS indice_siniestralidad_pct
FROM (SELECT ramo, COUNT(*) AS total_polizas, SUM(prima_anual) AS total_primas
      FROM POLIZAS GROUP BY ramo) r
LEFT JOIN (SELECT p3.ramo, SUM(pg3.monto_pago) AS total_pagado
           FROM PAGOS pg3
           JOIN SINIESTROS s3 ON pg3.siniestro_id = s3.siniestro_id
           JOIN POLIZAS p3    ON s3.poliza_id = p3.poliza_id
           GROUP BY p3.ramo) pg ON pg.ramo = r.ramo;

-- Vista: resumen por asegurado
CREATE OR REPLACE VIEW VW_RESUMEN_ASEGURADO AS
SELECT a.asegurado_id,
       CONCAT(a.nombre, ' ', a.apellido_paterno, ' ', IFNULL(a.apellido_materno, '')) AS asegurado,
       a.ciudad,
       COUNT(DISTINCT p.poliza_id) AS total_polizas,
       COUNT(s.siniestro_id) AS total_siniestros,
       IFNULL(SUM(s.monto_reclamado), 0) AS total_reclamado,
       (SELECT IFNULL(SUM(pg.monto_pago), 0)
        FROM PAGOS pg
        JOIN SINIESTROS s2 ON pg.siniestro_id = s2.siniestro_id
        JOIN POLIZAS p2    ON s2.poliza_id = p2.poliza_id
        WHERE p2.asegurado_id = a.asegurado_id) AS total_pagado
FROM ASEGURADOS a
LEFT JOIN POLIZAS p   ON p.asegurado_id = a.asegurado_id
LEFT JOIN SINIESTROS s ON s.poliza_id = p.poliza_id
GROUP BY a.asegurado_id, a.nombre, a.apellido_paterno, a.apellido_materno, a.ciudad;

-- Consultas sobre las vistas
SELECT * FROM VW_SINIESTRALIDAD_RAMO ORDER BY indice_siniestralidad_pct DESC;
SELECT * FROM VW_RESUMEN_ASEGURADO ORDER BY total_siniestros DESC;

-- =====================================================================
-- SECCIÓN 6: TRANSACCIONES Y PROCEDIMIENTOS ALMACENADOS
-- =====================================================================

-- PROCEDIMIENTO 1: SP_RegistrarSiniestro
-- Registra un siniestro nuevo validando que la póliza exista, esté
-- vigente, que la fecha del siniestro esté dentro de la vigencia y que
-- el monto reclamado no supere la suma asegurada. Todo dentro de una
-- transacción con rollback automático en caso de error.
DELIMITER //
CREATE PROCEDURE SP_RegistrarSiniestro(
    IN p_numero_siniestro VARCHAR(20),
    IN p_numero_poliza    VARCHAR(20),
    IN p_fecha_siniestro  DATE,
    IN p_causa            VARCHAR(30),
    IN p_descripcion      VARCHAR(255),
    IN p_monto_reclamado  DECIMAL(14,2)
)
BEGIN
    DECLARE v_poliza_id INT DEFAULT NULL;
    DECLARE v_estado    VARCHAR(20);
    DECLARE v_inicio    DATE;
    DECLARE v_fin       DATE;
    DECLARE v_suma      DECIMAL(14,2);
    DECLARE v_error     VARCHAR(500);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        GET DIAGNOSTICS CONDITION 1 v_error = MESSAGE_TEXT;
        SELECT CONCAT('Error: no se pudo registrar el siniestro - ', v_error) AS Resultado;
    END;

    START TRANSACTION;

    SELECT poliza_id, estado, fecha_inicio, fecha_fin, suma_asegurada
      INTO v_poliza_id, v_estado, v_inicio, v_fin, v_suma
      FROM POLIZAS
     WHERE numero_poliza = p_numero_poliza;

    IF v_poliza_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La póliza indicada no existe';
    END IF;
    IF v_estado <> 'VIGENTE' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La póliza no está vigente';
    END IF;
    IF p_fecha_siniestro < v_inicio OR p_fecha_siniestro > v_fin THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La fecha del siniestro está fuera de la vigencia de la póliza';
    END IF;
    IF p_monto_reclamado <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El monto reclamado debe ser mayor a cero';
    END IF;
    IF p_monto_reclamado > v_suma THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El monto reclamado supera la suma asegurada';
    END IF;

    INSERT INTO SINIESTROS (numero_siniestro, poliza_id, fecha_siniestro,
                            fecha_reporte, causa, descripcion,
                            monto_reclamado, monto_aprobado, estado)
    VALUES (p_numero_siniestro, v_poliza_id, p_fecha_siniestro,
            CURDATE(), p_causa, p_descripcion,
            p_monto_reclamado, NULL, 'REPORTADO');

    COMMIT;
    SELECT 'Siniestro registrado correctamente' AS Resultado;
END //
DELIMITER ;

-- PROCEDIMIENTO 2: SP_RegistrarPago
-- Registra el pago de un siniestro aprobado. Valida que el siniestro
-- esté APROBADO y que el pago no exceda el saldo pendiente del monto
-- aprobado. Si el pago completa el monto aprobado, el siniestro pasa
-- a estado PAGADO. Todo en una sola transacción.
DELIMITER //
CREATE PROCEDURE SP_RegistrarPago(
    IN p_siniestro_id INT,
    IN p_monto_pago   DECIMAL(14,2),
    IN p_metodo_pago  VARCHAR(20)
)
BEGIN
    DECLARE v_estado   VARCHAR(20);
    DECLARE v_aprobado DECIMAL(14,2);
    DECLARE v_pagado   DECIMAL(14,2) DEFAULT 0;
    DECLARE v_error    VARCHAR(500);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        GET DIAGNOSTICS CONDITION 1 v_error = MESSAGE_TEXT;
        SELECT CONCAT('Error: no se pudo registrar el pago - ', v_error) AS Resultado;
    END;

    START TRANSACTION;

    SELECT estado, monto_aprobado INTO v_estado, v_aprobado
      FROM SINIESTROS
     WHERE siniestro_id = p_siniestro_id;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El siniestro indicado no existe';
    END IF;
    IF v_estado <> 'APROBADO' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo se pueden pagar siniestros en estado APROBADO';
    END IF;
    IF p_monto_pago <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El monto del pago debe ser mayor a cero';
    END IF;

    SELECT IFNULL(SUM(monto_pago), 0) INTO v_pagado
      FROM PAGOS
     WHERE siniestro_id = p_siniestro_id;

    IF v_pagado + p_monto_pago > v_aprobado THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El pago excede el saldo pendiente del monto aprobado';
    END IF;

    INSERT INTO PAGOS (siniestro_id, fecha_pago, monto_pago, metodo_pago)
    VALUES (p_siniestro_id, CURDATE(), p_monto_pago, p_metodo_pago);

    IF v_pagado + p_monto_pago = v_aprobado THEN
        UPDATE SINIESTROS
           SET estado = 'PAGADO'
         WHERE siniestro_id = p_siniestro_id;
    END IF;

    COMMIT;
    SELECT 'Pago registrado correctamente' AS Resultado;
END //
DELIMITER ;

-- PROCEDIMIENTO 3: SP_RenovarPoliza
-- Renueva una póliza por un año más: actualiza las fechas de vigencia
-- y la prima anual, y la deja en estado VIGENTE, en una transacción.
DELIMITER //
CREATE PROCEDURE SP_RenovarPoliza(
    IN p_numero_poliza VARCHAR(20),
    IN p_nueva_prima   DECIMAL(12,2)
)
BEGIN
    DECLARE v_poliza_id INT DEFAULT NULL;
    DECLARE v_fin       DATE;
    DECLARE v_error     VARCHAR(500);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        GET DIAGNOSTICS CONDITION 1 v_error = MESSAGE_TEXT;
        SELECT CONCAT('Error: no se pudo renovar la póliza - ', v_error) AS Resultado;
    END;

    START TRANSACTION;

    SELECT poliza_id, fecha_fin INTO v_poliza_id, v_fin
      FROM POLIZAS
     WHERE numero_poliza = p_numero_poliza;

    IF v_poliza_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La póliza indicada no existe';
    END IF;
    IF p_nueva_prima <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La nueva prima debe ser mayor a cero';
    END IF;

    UPDATE POLIZAS
       SET fecha_inicio = v_fin + INTERVAL 1 DAY,
           fecha_fin    = v_fin + INTERVAL 1 YEAR,
           prima_anual  = p_nueva_prima,
           estado       = 'VIGENTE'
     WHERE poliza_id = v_poliza_id;

    COMMIT;
    SELECT 'Póliza renovada correctamente' AS Resultado;
END //
DELIMITER ;

-- =====================================================================
-- SECCIÓN 7: EJEMPLOS DE USO DE LOS PROCEDIMIENTOS
-- =====================================================================

-- Ejemplo 1: registrar un siniestro válido en una póliza vigente
CALL SP_RegistrarSiniestro('SIN-2024-017', 'POL-2024-002', '2024-12-01',
                           'ACCIDENTE', 'Choque leve en estacionamiento', 9500.00);

-- Ejemplo 2: pagar por completo un siniestro aprobado (pasa a PAGADO)
CALL SP_RegistrarPago(6, 29500.00, 'TRANSFERENCIA');

-- Ejemplo 3: renovar una póliza vencida por un año más
CALL SP_RenovarPoliza('POL-2023-001', 13900.00);

-- Ejemplo 4 (debe fallar): siniestro en una póliza cancelada o vencida
-- CALL SP_RegistrarSiniestro('SIN-2024-018', 'POL-2022-005', '2024-01-10',
--                            'ROBO', 'Intento de registro inválido', 5000.00);

-- Ejemplo 5 (debe fallar): pago mayor al monto aprobado
-- CALL SP_RegistrarPago(13, 999999.00, 'TRANSFERENCIA');

-- =====================================================================
-- SECCIÓN 8: VERIFICACIÓN DE INTEGRIDAD Y RESUMEN FINAL
-- =====================================================================

-- Conteos por tabla
SELECT 'ASEGURADOS' AS tabla, COUNT(*) AS registros FROM ASEGURADOS
UNION ALL SELECT 'POLIZAS', COUNT(*) FROM POLIZAS
UNION ALL SELECT 'SINIESTROS', COUNT(*) FROM SINIESTROS
UNION ALL SELECT 'PAGOS', COUNT(*) FROM PAGOS
UNION ALL SELECT 'EVALUACIONES_RIESGO', COUNT(*) FROM EVALUACIONES_RIESGO;

-- Integridad referencial: siniestros sin póliza válida (debe ser 0)
SELECT COUNT(*) AS siniestros_huerfanos
FROM SINIESTROS s
LEFT JOIN POLIZAS p ON s.poliza_id = p.poliza_id
WHERE p.poliza_id IS NULL;

-- Verificación del ejemplo 2: el siniestro 6 debe aparecer como PAGADO
SELECT numero_siniestro, estado, monto_aprobado
FROM SINIESTROS
WHERE siniestro_id = 6;

-- Resumen final del sistema
SELECT * FROM VW_SINIESTRALIDAD_RAMO ORDER BY total_primas DESC;
