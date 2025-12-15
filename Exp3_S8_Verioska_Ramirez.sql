
 --- USUARIO: ADMIN ,  CASO 1 – SEGURIDAD ---
CREATE USER PRY2205_USER1 IDENTIFIED BY user1
DEFAULT TABLESPACE DATA
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON DATA;

CREATE USER PRY2205_USER2 IDENTIFIED BY user2
DEFAULT TABLESPACE DATA
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON DATA;

CREATE ROLE PRY2205_ROL_D;
CREATE ROLE PRY2205_ROL_P;

GRANT CREATE SESSION TO PRY2205_USER1;
GRANT CREATE SESSION TO PRY2205_USER2;

GRANT PRY2205_ROL_D TO PRY2205_USER1;
GRANT PRY2205_ROL_P TO PRY2205_USER2;

GRANT CREATE TABLE, CREATE VIEW, CREATE INDEX,
      CREATE SYNONYM, CREATE PUBLIC SYNONYM
TO PRY2205_ROL_D;

GRANT CREATE TABLE, CREATE SEQUENCE, CREATE TRIGGER
TO PRY2205_ROL_P;


--- USUARIO: PRY2205_USER1 , SINÓNIMOS Y PERMISOS ----
  

CREATE PUBLIC SYNONYM PUB_LIBRO FOR PRY2205_USER1.LIBRO;
CREATE PUBLIC SYNONYM PUB_EJEMPLAR FOR PRY2205_USER1.EJEMPLAR;
CREATE PUBLIC SYNONYM PUB_PRESTAMO FOR PRY2205_USER1.PRESTAMO;
CREATE PUBLIC SYNONYM PUB_ALUMNO FOR PRY2205_USER1.ALUMNO;
CREATE PUBLIC SYNONYM PUB_CARRERA FOR PRY2205_USER1.CARRERA;

GRANT SELECT ON LIBRO TO PRY2205_ROL_P;
GRANT SELECT ON EJEMPLAR TO PRY2205_ROL_P;
GRANT SELECT ON PRESTAMO TO PRY2205_ROL_P;
GRANT SELECT ON ALUMNO TO PRY2205_ROL_P;
GRANT SELECT ON CARRERA TO PRY2205_ROL_P;

---- USUARIO: PRY2205_USER2, CASO 2 – CONTROL STOCK BIBLIOGRÁFICO ---


CREATE SEQUENCE SEQ_CONTROL_STOCK START WITH 1 INCREMENT BY 1;

CREATE TABLE CONTROL_STOCK_LIBROS AS
SELECT
    SEQ_CONTROL_STOCK.NEXTVAL                   AS ID_CONTROL,
    l.libroid                                   AS LIBRO_ID,
    l.nombre_libro                              AS NOMBRE_LIBRO,
    COUNT(e.ejemplarid)                         AS TOTAL_EJEMPLARES,
    COUNT(p.prestamoid)                         AS EN_PRESTAMO,
    COUNT(e.ejemplarid) - COUNT(p.prestamoid)  AS DISPONIBLES,
    ROUND((COUNT(p.prestamoid) / COUNT(e.ejemplarid)) * 100) AS PORCENTAJE_PRESTAMO,
    CASE
        WHEN (COUNT(e.ejemplarid) - COUNT(p.prestamoid)) > 2 THEN 'S'
        ELSE 'N'
    END AS STOCK_CRITICO
FROM PUB_LIBRO l
JOIN PUB_EJEMPLAR e
  ON l.libroid = e.libroid
LEFT JOIN PUB_PRESTAMO p
  ON e.ejemplarid = p.ejemplarid
 AND e.libroid = p.libroid
 AND EXTRACT(YEAR FROM p.fecha_inicio) = EXTRACT(YEAR FROM SYSDATE) - 2
 AND p.empleadoid IN (190,180,150)
GROUP BY l.libroid, l.nombre_libro
ORDER BY l.libroid;


--- USUARIO: PRY2205_USER1 CASO 3 – VISTA MULTAS ----

CREATE OR REPLACE VIEW VW_DETALLE_MULTAS AS
SELECT
    p.prestamoid                                       AS ID_PRESTAMO,
    a.nombre || ' ' || a.apaterno || ' ' || a.amaterno AS NOMBRE_ALUMNO,
    c.descripcion                                     AS CARRERA,
    l.libroid                                         AS LIBRO_ID,
    l.precio                                          AS VALOR_LIBRO,
    p.fecha_termino                                   AS FECHA_TERMINO,
    p.fecha_entrega                                   AS FECHA_ENTREGA,
    (p.fecha_entrega - p.fecha_termino)               AS DIAS_ATRASO,
    ROUND((p.fecha_entrega - p.fecha_termino) * l.precio * 0.03) AS VALOR_MULTA,
    ROUND((p.fecha_entrega - p.fecha_termino) * l.precio * 0.03 *
        NVL((SELECT (1 - (r.porc_rebaja_multa / 100))
             FROM REBAJA_MULTA r
             WHERE r.carreraid = c.carreraid),1))     AS VALOR_MULTA_REBAJADA
FROM PRESTAMO p
JOIN ALUMNO a   ON p.alumnoid = a.alumnoid
JOIN CARRERA c  ON a.carreraid = c.carreraid
JOIN EJEMPLAR e ON p.ejemplarid = e.ejemplarid AND p.libroid = e.libroid
JOIN LIBRO l    ON e.libroid = l.libroid
WHERE EXTRACT(YEAR FROM p.fecha_termino) = EXTRACT(YEAR FROM SYSDATE) - 2
  AND p.fecha_entrega > p.fecha_termino
ORDER BY p.fecha_entrega DESC;


--- CASO 3.2 – ÍNDICES ----

CREATE INDEX IDX_PRESTAMO_FECHAS ON PRESTAMO (fecha_termino, fecha_entrega);
CREATE INDEX IDX_PRESTAMO_EJEMPLAR ON PRESTAMO (ejemplarid, libroid);
CREATE INDEX IDX_EJEMPLAR_LIBRO ON EJEMPLAR (libroid);
