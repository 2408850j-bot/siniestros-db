# SINIESTROS DB — Sistema de Análisis de Siniestros y Probabilidades en Aseguradoras

Base de datos relacional en **MySQL / MariaDB** que modela la operación de una aseguradora (asegurados, pólizas, siniestros, pagos y evaluaciones actuariales de riesgo) y la explota con consultas de análisis orientadas a la gestión actuarial: siniestralidad por ramo, probabilidad empírica de siniestro, severidad por causa y rentabilidad de la cartera.

> **Autora:** Mya Camila Esquivel Villanueva — Licenciatura en Actuaría y Ciencia de Datos, UMSNH.
> El fundamento teórico, la metodología de diseño y la discusión de resultados están en [`documento_teorico.md`](documento_teorico.md).

---

## 📋 Contenido del repositorio

| Archivo | Descripción |
|---|---|
| `siniestros_db.sql` | Script completo y ejecutable: crea la base, las 5 tablas, carga los datos, define índices, vistas y procedimientos almacenados, y ejecuta las 16 consultas de análisis. |
| `documento_teorico.md` | Documento teórico y metodológico del proyecto. |
| `datos/asegurados.csv` | Catálogo de asegurados (10 registros). |
| `datos/polizas.csv` | Pólizas por ramo (14 registros). |
| `datos/siniestros.csv` | Siniestros reportados (16 registros). |
| `datos/pagos.csv` | Pagos de indemnización (12 registros). |
| `datos/evaluaciones_riesgo.csv` | Evaluaciones actuariales de riesgo (10 registros). |

Los archivos CSV son la versión tabular de los mismos datos que carga el script SQL; se incluyen como insumo de datos reutilizable (por ejemplo, para el proyecto de [análisis de siniestralidad](https://github.com/2408850j-bot/analisis-siniestralidad)).

## 🗄️ Modelo de datos

Cinco tablas relacionadas, normalizadas hasta la **tercera forma normal (3FN)**:

| Tabla | Descripción | Relaciones |
|---|---|---|
| `ASEGURADOS` | Catálogo de clientes de la aseguradora. | Padre de `POLIZAS` y `EVALUACIONES_RIESGO`. |
| `POLIZAS` | Contratos por ramo (VIDA, AUTO, SALUD, HOGAR, GASTOS_MEDICOS) con suma asegurada, prima anual y deducible. | Un asegurado tiene muchas pólizas (1:N). |
| `SINIESTROS` | Eventos reportados contra una póliza, con causa, monto reclamado, monto aprobado y estado del trámite. | Una póliza tiene muchos siniestros (1:N). |
| `PAGOS` | Indemnizaciones pagadas por siniestro, en una o varias exhibiciones. | Un siniestro tiene muchos pagos (1:N). |
| `EVALUACIONES_RIESGO` | Evaluación actuarial por asegurado: puntaje, nivel de riesgo y probabilidad estimada de siniestro anual. | Un asegurado tiene muchas evaluaciones (1:N). |

La integridad se garantiza con llaves primarias y foráneas (`ON DELETE RESTRICT` en la cadena operativa y `CASCADE` solo en evaluaciones), restricciones `UNIQUE` (número de póliza, número de siniestro, correo), y restricciones `CHECK` (fechas coherentes, montos positivos, probabilidad entre 0 y 1).

## 🔎 Consultas de análisis (16)

El script incluye 16 consultas DML comentadas, entre ellas:

1. Siniestros y monto reclamado por ramo.
2. **Probabilidad empírica** de siniestro por ramo (pólizas con siniestro / total de pólizas).
3. **Índice de siniestralidad por ramo** (pagado / primas), calculado con subconsultas para no duplicar primas al unir tablas.
4. Severidad promedio por causa.
5. Tasa de aprobación y rechazo por ramo.
6. Asegurados con más siniestros.
7. Siniestros por año y mes (estacionalidad).
8. Monto reclamado contra monto aprobado.
9. Pólizas vigentes sin siniestros (clientes de bajo riesgo).
10. Siniestros por nivel de riesgo (validación del modelo de evaluación).
11. Frecuencia por grupo de edad del asegurado.
12. Pagos por año y método de pago.
13. Los 5 siniestros más costosos.
14. Siniestros por ciudad.
15. Primas contra pagos por cohorte de pólizas.
16. Tablero general (dashboard) con los indicadores globales en una fila.

Además define **2 vistas** (`VW_SINIESTRALIDAD_RAMO` y `VW_RESUMEN_ASEGURADO`), **5 índices** de optimización y **3 procedimientos almacenados transaccionales**: `SP_RegistrarSiniestro`, `SP_RegistrarPago` y `SP_RenovarPoliza`, con validaciones de negocio y `ROLLBACK` automático ante errores.

## ✅ Requisitos

- **MySQL 8.0+** o **MariaDB 10.4+** (se usan `CHECK` constraints, `ENUM` y procedimientos almacenados).
- Un cliente para ejecutar el script: la terminal `mysql`, MySQL Workbench, HeidiSQL, DBeaver o phpMyAdmin.
- Sin dependencias adicionales: es SQL estándar del motor.

## ▶️ Instrucciones de ejecución paso a paso

### Opción A — Desde la terminal

1. Clona o descarga este repositorio y entra a su carpeta:
   ```bash
   git clone https://github.com/2408850j-bot/siniestros-db.git
   cd siniestros-db
   ```
2. Ejecuta el script completo contra tu servidor local:
   ```bash
   mysql -u root -p < siniestros_db.sql
   ```
   El script crea la base `SINIESTROS_DB`, por lo que **es idempotente**: puedes ejecutarlo de nuevo y reconstruirá todo desde cero (primero elimina las tablas en orden inverso a sus dependencias).
3. Verifica el resultado conectándote a la base:
   ```bash
   mysql -u root -p -e "USE SINIESTROS_DB; SELECT * FROM VW_SINIESTRALIDAD_RAMO;"
   ```

### Opción B — Desde MySQL Workbench (o un cliente gráfico)

1. Abre el archivo `siniestros_db.sql` en el editor SQL.
2. Ejecuta el script completo (botón del rayo ⚡ / *Execute All*).
3. Refresca el panel de esquemas: aparecerá la base `SINIESTROS_DB` con sus tablas, vistas y rutinas.

> **Nota sobre la sección 7 del script:** incluye ejemplos de uso de los procedimientos. Dos de ellos modifican datos a propósito (registran el siniestro `SIN-2024-017` y pagan por completo el siniestro 6, que pasa a estado `PAGADO`); los ejemplos 4 y 5 están comentados porque están diseñados para fallar y demostrar el `ROLLBACK`. Los indicadores citados abajo corresponden a los datos base cargados en la sección 3.

## 📊 Resultados principales (datos base)

| Indicador | Valor |
|---|---|
| Primas totales de la cartera | $203,800.00 |
| Total pagado en indemnizaciones | $1,047,300.00 |
| Siniestralidad global (pagado / primas) | 513.89 % |
| Ramo con más siniestros | AUTO: 9 siniestros, $701,500.00 reclamados |
| Índice de siniestralidad HOGAR | 1,447.49 % (primas $21,900.00, pagado $317,000.00) |
| Índice de siniestralidad AUTO | 647.38 % (primas $82,100.00, pagado $531,500.00) |
| Índice de siniestralidad GASTOS_MEDICOS | 308.80 % |
| Índice de siniestralidad SALUD | 181.82 % |
| Índice de siniestralidad VIDA | 0.00 % (sin siniestros en el periodo) |

La lectura actuarial de estos resultados y sus implicaciones de tarificación se desarrollan en el documento teórico.

## 🛠️ Tecnologías

`MySQL` · `MariaDB` · `SQL (DDL, DML, procedimientos almacenados)` · Modelado entidad-relación · Normalización 3FN

## 📄 Autoría

Proyecto de autoría propia, desarrollado para la asignatura de Administración y Manejo de Bases de Datos. Los datos de asegurados son ficticios y se generaron con fines académicos.
