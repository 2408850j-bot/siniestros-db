# Documento Teórico y Metodológico
## SINIESTROS DB — Sistema de Análisis de Siniestros y Probabilidades en Aseguradoras

**Autora:** Mya Camila Esquivel Villanueva
**Programa:** Licenciatura en Actuaría y Ciencia de Datos — Universidad Michoacana de San Nicolás de Hidalgo (UMSNH)
**Producto asociado:** `siniestros_db.sql` (MySQL / MariaDB)

---

## 1. Problemática (el porqué)

Una aseguradora vende protección contra eventos inciertos: cobra hoy una prima cierta a cambio de pagar mañana una indemnización incierta. Su viabilidad depende de conocer, con datos, tres cosas: **qué tan seguido** ocurren los siniestros (frecuencia), **qué tan caros** son cuando ocurren (severidad) y **si lo cobrado en primas alcanza** para pagarlos (siniestralidad). Cuando esa información vive en hojas sueltas, registros en papel o sistemas que no se comunican, la empresa decide a ciegas: no puede detectar qué ramo pierde dinero, qué clientes concentran el riesgo ni si su modelo de evaluación de clientes predice bien.

El problema que resuelve este proyecto es, por tanto, doble:

1. **Operativo:** registrar de forma íntegra y sin duplicidades la cadena completa del negocio: quién es el asegurado, qué pólizas tiene, qué siniestros reporta y cuánto se le paga.
2. **Analítico/actuarial:** transformar esos registros en los indicadores con los que se gestiona el riesgo: probabilidad empírica de siniestro, severidad promedio e índice de siniestralidad por ramo.

## 2. Objetivo e impacto (el para qué)

**Objetivo general.** Diseñar e implementar una base de datos relacional normalizada que soporte la operación básica de una aseguradora y su análisis actuarial, garantizando integridad referencial, reglas de negocio ejecutadas en el propio motor y consultas de análisis reproducibles.

**Objetivos específicos.**

- Modelar las entidades del dominio (asegurados, pólizas, siniestros, pagos y evaluaciones de riesgo) y sus relaciones.
- Normalizar el esquema hasta la tercera forma normal para eliminar redundancias y anomalías de actualización.
- Hacer cumplir las reglas del negocio dentro de la base de datos (restricciones e integridad referencial), no solo en la aplicación.
- Automatizar los procesos críticos (registro de siniestros, registro de pagos y renovación de pólizas) con procedimientos almacenados transaccionales.
- Producir indicadores actuariales por ramo y validar si la evaluación de riesgo de los asegurados se corresponde con la siniestralidad observada.

**Impacto esperado.** Con esta estructura, la aseguradora puede identificar ramos deficitarios (en los datos de prueba, HOGAR y AUTO pagan mucho más de lo que recaudan), revisar su tarificación, reconocer a los clientes sin siniestros como candidatos a bonificación y auditar la calidad de su modelo de evaluación de riesgo. Es, en pequeña escala, el sistema de información sobre el que trabaja un actuario de una compañía de seguros.

## 3. Fundamento teórico (el cómo conceptual)

### 3.1 Modelo entidad-relación y modelo relacional

El diseño parte del **modelo entidad-relación (E-R)**: se identifican las entidades del dominio, sus atributos y las relaciones entre ellas con su cardinalidad. En este dominio todas las relaciones estructurales son **uno a muchos (1:N)**: un asegurado contrata muchas pólizas; una póliza ampara muchos siniestros; un siniestro puede pagarse en varias exhibiciones; un asegurado recibe muchas evaluaciones de riesgo a lo largo del tiempo. Al pasar al modelo relacional, cada entidad se convierte en una tabla y cada relación 1:N se representa colocando la llave primaria del lado "uno" como **llave foránea** en la tabla del lado "muchos".

### 3.2 Normalización hasta la tercera forma normal

La normalización es el proceso de descomponer las tablas para que cada hecho se almacene una sola vez:

- **Primera forma normal (1FN):** todos los atributos son atómicos y no hay grupos repetidos. Por ejemplo, los pagos no se guardan como una lista dentro del siniestro, sino como filas propias en `PAGOS`.
- **Segunda forma normal (2FN):** todo atributo no llave depende de la totalidad de la llave primaria. Con llaves primarias simples (identificadores autoincrementales) esta condición se satisface por construcción.
- **Tercera forma normal (3FN):** ningún atributo no llave depende de otro atributo no llave (no hay dependencias transitivas). Por eso el ramo, la prima y la suma asegurada viven en `POLIZAS` y no se repiten en cada siniestro: el siniestro solo guarda la llave foránea `poliza_id`. Si una prima cambia, se actualiza en un solo lugar y todas las consultas ven el dato correcto.

El costo de normalizar (más uniones al consultar) se compensa con índices, como se describe en 3.5.

### 3.3 Integridad referencial y reglas de negocio

La **integridad referencial** exige que toda llave foránea apunte a una fila existente. El esquema la refuerza con acciones explícitas:

- `ON DELETE RESTRICT` en la cadena operativa (asegurados → pólizas → siniestros → pagos): impide borrar un asegurado con pólizas o un siniestro con pagos, protegiendo el historial financiero.
- `ON DELETE CASCADE` únicamente en `EVALUACIONES_RIESGO`, porque una evaluación sin asegurado carece de sentido y no tiene impacto financiero.
- Restricciones `UNIQUE` para identificadores de negocio (número de póliza, número de siniestro, correo electrónico) y restricciones `CHECK` para reglas de dominio: la vigencia debe cerrar después de abrir (`fecha_fin > fecha_inicio`), los montos deben ser positivos, el puntaje de riesgo debe estar entre 0 y 100 y la probabilidad anual entre 0 y 1.

### 3.4 Transacciones y propiedades ACID

Registrar un pago no es una sola operación: hay que validar el estado del siniestro, verificar que el pago no exceda el saldo aprobado, insertar el pago y, si con él se liquida el siniestro, cambiar su estado. Si algo falla a la mitad, la base quedaría en un estado falso. Por eso los procedimientos almacenados envuelven estas operaciones en **transacciones** que cumplen las propiedades **ACID**:

- **Atomicidad:** la transacción se confirma completa (`COMMIT`) o se deshace completa (`ROLLBACK`); un manejador de errores (`EXIT HANDLER FOR SQLEXCEPTION`) garantiza el rollback ante cualquier fallo.
- **Consistencia:** las validaciones de negocio (la póliza existe y está vigente, el siniestro está aprobado, el pago no supera el saldo) se verifican dentro de la transacción antes de confirmar.
- **Aislamiento y durabilidad:** las proporciona el motor (InnoDB) con sus niveles de aislamiento y el registro de transacciones.

### 3.5 Índices y vistas

Los **índices** sobre las llaves foráneas y las fechas (`idx_siniestros_poliza`, `idx_polizas_asegurado`, `idx_pagos_siniestro`, entre otros) aceleran las uniones y los filtros frecuentes a costa de un pequeño espacio adicional. Las **vistas** encapsulan consultas de uso recurrente como objetos permanentes: `VW_SINIESTRALIDAD_RAMO` entrega el tablero de siniestralidad por ramo y `VW_RESUMEN_ASEGURADO` el historial consolidado por cliente. Un detalle metodológico importante: en la vista de siniestralidad las primas se suman en una subconsulta independiente, porque unir pólizas con siniestros y pagos en un solo `JOIN` duplicaría la prima de cada póliza tantas veces como siniestros y pagos tuviera, inflando el denominador del índice.

### 3.6 Indicadores actuariales utilizados

- **Probabilidad empírica (frecuencia relativa):** pólizas del ramo que presentaron al menos un siniestro entre el total de pólizas del ramo. Es el estimador más simple de la probabilidad de siniestro.
- **Severidad:** monto promedio de los siniestros, global o por causa.
- **Índice de siniestralidad:** cociente entre lo pagado en indemnizaciones y lo cobrado en primas, por ramo y global. Un índice mayor a 100 % significa que el ramo pagó más de lo que recaudó: es deficitario antes de gastos.

## 4. Metodología (el cómo práctico, paso a paso)

1. **Análisis del dominio.** Se estudió el ciclo de vida del seguro: contratación, vigencia, ocurrencia del siniestro, evaluación, aprobación y pago, además de la evaluación actuarial del cliente.
2. **Diseño conceptual (E-R).** Se definieron las cinco entidades, sus atributos y las relaciones 1:N entre ellas.
3. **Diseño lógico.** Se tradujo el modelo E-R a tablas, se eligieron llaves primarias autoincrementales y se aplicó la normalización hasta 3FN, verificando que ningún atributo no llave dependiera transitivamente de la llave.
4. **Diseño físico.** Se fijaron tipos de datos (`DECIMAL` para dinero, nunca flotantes; `ENUM` para catálogos cerrados; `DATE` para fechas), restricciones `CHECK` y `UNIQUE`, acciones referenciales e índices.
5. **Carga de datos de prueba.** Se poblaron las tablas con una cartera ficticia pero coherente (10 asegurados, 14 pólizas, 16 siniestros, 12 pagos, 10 evaluaciones) que incluye casos límite: un siniestro rechazado, uno en evaluación, pagos en varias exhibiciones y pólizas de los cinco ramos.
6. **Consultas de análisis.** Se escribieron y comentaron 16 consultas DML que responden preguntas de gestión concretas, cuidando no duplicar montos en las agregaciones con uniones.
7. **Automatización transaccional.** Se implementaron los tres procedimientos almacenados con validaciones y manejo de errores, junto con ejemplos de uso correctos e incorrectos.
8. **Verificación.** Se comprobó la integridad (conteos por tabla, ausencia de siniestros huérfanos) y la consistencia de los indicadores contra sumas calculadas por separado.

## 5. Resultados

Sobre los datos base, el sistema produce entre otros los siguientes resultados:

- La cartera cobra **$203,800.00** en primas y ha pagado **$1,047,300.00** en indemnizaciones: una siniestralidad global de **513.89 %**, insostenible, que el desglose por ramo permite explicar.
- **AUTO** concentra la frecuencia: 9 de los 16 siniestros y **$701,500.00** reclamados; su índice de siniestralidad es **647.38 %**.
- **HOGAR** es el ramo más deficitario en términos relativos: con solo $21,900.00 de primas pagó $317,000.00 (un incendio de $196,000.00 y una inundación de $121,000.00), índice de **1,447.49 %**.
- **GASTOS_MEDICOS** (308.80 %) y **SALUD** (181.82 %) también pagan más de lo que recaudan; **VIDA** no registra siniestros en el periodo (0 %).
- La probabilidad empírica de siniestro es 1.00 en AUTO, SALUD y GASTOS_MEDICOS (todas sus pólizas tuvieron al menos un siniestro en la muestra), 0.67 en HOGAR y 0.00 en VIDA.

**Interpretación.** La muestra es pequeña y deliberadamente adversa, pero el ejercicio demuestra el punto central: sin un sistema que agregue la operación por ramo, la aseguradora no vería que su problema no es "los siniestros" en general, sino la combinación de frecuencia alta en AUTO y severidad extrema en HOGAR, que exigen respuestas distintas (tarificación y deducibles en el primer caso; inspección de riesgos y reaseguro en el segundo).

## 6. Conclusiones

- El modelo en 3FN con integridad referencial declarativa hace que la base **se defienda sola**: los datos inválidos se rechazan en el motor, no en la buena voluntad de quien captura.
- Encapsular los procesos críticos en transacciones con validaciones reproduce, a escala académica, la lógica de los sistemas reales de una aseguradora.
- Las consultas de análisis convierten el registro operativo en información actuarial accionable: frecuencia, severidad y siniestralidad por ramo son la materia prima de la tarificación.

## 7. Referencias

- Elmasri, R. y Navathe, S. B. (2016). *Fundamentals of Database Systems* (7.ª ed.). Pearson.
- Silberschatz, A., Korth, H. F. y Sudarshan, S. (2020). *Database System Concepts* (7.ª ed.). McGraw-Hill.
- MySQL 8.0 Reference Manual: restricciones `CHECK`, transacciones y procedimientos almacenados. Oracle.
- Bowers, N. L. et al. (1997). *Actuarial Mathematics* (2.ª ed.). Society of Actuaries. (Para los indicadores de frecuencia, severidad y siniestralidad.)
