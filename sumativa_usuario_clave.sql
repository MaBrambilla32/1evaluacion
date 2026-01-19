--- bloque pl/sql anonimo para generar usuario y clave ---
DECLARE
   --- variable bind para fecha de proceso ---
   v_fecha_proceso DATE := SYSDATE;

   --- variables escalares de empleado usando %TYPE ---
   v_run             empleado.numrun_emp%TYPE;
   v_dv              empleado.dvrun_emp%TYPE;
   v_pnombre         empleado.pnombre_emp%TYPE;
   v_snombre         empleado.snombre_emp%TYPE;
   v_appaterno       empleado.appaterno_emp%TYPE;
   v_apmaterno       empleado.apmaterno_emp%TYPE;
   v_sueldo          empleado.sueldo_base%TYPE;
   v_fecha_nac       empleado.fecha_nac%TYPE;
   v_fecha_cont      empleado.fecha_contrato%TYPE;
   v_nombre_estado   estado_civil.nombre_estado_civil%TYPE;

   --- variables para usuario_clave ---
   v_nombre_completo usuario_clave.nombre_empleado%TYPE;
   v_nombre_usuario  usuario_clave.nombre_usuario%TYPE;
   v_clave_usuario   usuario_clave.clave_usuario%TYPE;

   --- variable auxiliar para letras del apellido ---
   v_letras_ap       VARCHAR2(2);

   --- variables de control ---
   v_anios_trabajo NUMBER;
   v_contador      NUMBER := 0;
   v_total_emp     NUMBER;

BEGIN
   --- sentencia sql: truncar tabla usuario_clave para ejecuciones repetidas ---
   EXECUTE IMMEDIATE 'TRUNCATE TABLE usuario_clave';

   --- sentencia sql: contar total de empleados ---
   SELECT COUNT(*)
   INTO v_total_emp
   FROM empleado;

   --- ciclo de procesamiento de empleados desde id_emp 100 hasta 320 ---
   FOR i IN 100..320 LOOP
      BEGIN
         --- sentencia sql: obtener datos del empleado y estado civil ---
         SELECT e.numrun_emp,
                e.dvrun_emp,
                e.pnombre_emp,
                e.snombre_emp,
                e.appaterno_emp,
                e.apmaterno_emp,
                e.sueldo_base,
                e.fecha_nac,
                e.fecha_contrato,
                ec.nombre_estado_civil
         INTO   v_run,
                v_dv,
                v_pnombre,
                v_snombre,
                v_appaterno,
                v_apmaterno,
                v_sueldo,
                v_fecha_nac,
                v_fecha_cont,
                v_nombre_estado
         FROM empleado e
         JOIN estado_civil ec
           ON e.id_estado_civil = ec.id_estado_civil
         WHERE e.id_emp = i;

         --- calculo del nombre completo ---
         v_nombre_completo := v_pnombre || ' ' || NVL(v_snombre,'') || ' ' || v_appaterno || ' ' || NVL(v_apmaterno,'');

         --- calculo de anios trabajados redondeados ---
         v_anios_trabajo := ROUND(MONTHS_BETWEEN(v_fecha_proceso, v_fecha_cont)/12);

         --- generacion de nombre de usuario ---
         v_nombre_usuario := LOWER(SUBSTR(v_nombre_estado,1,1)) ||
                             LOWER(SUBSTR(v_pnombre,1,3)) ||
                             LENGTH(v_pnombre) || '*' ||
                             MOD(v_sueldo,10) ||
                             v_dv ||
                             v_anios_trabajo;

         IF v_anios_trabajo < 10 THEN
            v_nombre_usuario := v_nombre_usuario || 'x';
         END IF;

         --- generacion de letras del apellido segun estado civil ---
         CASE UPPER(v_nombre_estado)
            WHEN 'CASADO' THEN
               v_letras_ap := SUBSTR(v_appaterno,1,2);
            WHEN 'ACUERDO DE UNION CIVIL' THEN
               v_letras_ap := SUBSTR(v_appaterno,1,2);
            WHEN 'SOLTERO' THEN
               v_letras_ap := SUBSTR(v_appaterno,1,1) || SUBSTR(v_appaterno,LENGTH(v_appaterno),1);
            WHEN 'DIVORCIADO' THEN
               v_letras_ap := SUBSTR(v_appaterno,1,1) || SUBSTR(v_appaterno,LENGTH(v_appaterno),1);
            WHEN 'VIUDO' THEN
               v_letras_ap := SUBSTR(v_appaterno,LENGTH(v_appaterno)-2,2);
            WHEN 'SEPARADO' THEN
               v_letras_ap := SUBSTR(v_appaterno,LENGTH(v_appaterno)-1,2);
            ELSE
               v_letras_ap := SUBSTR(v_appaterno,1,2);
         END CASE;

         v_letras_ap := LOWER(v_letras_ap);

         --- generacion de clave de usuario ---
         v_clave_usuario := SUBSTR(v_run,3,1) ||
                            (EXTRACT(YEAR FROM v_fecha_nac)+2) ||
                            LPAD(MOD(v_sueldo-1,1000),3,'0') ||
                            v_letras_ap ||
                            i ||
                            TO_CHAR(v_fecha_proceso,'MMYYYY');

         --- sentencia sql: insercion del registro generado en usuario_clave ---
         INSERT INTO usuario_clave
         VALUES (
            i,
            v_run,
            v_dv,
            v_nombre_completo,
            v_nombre_usuario,
            v_clave_usuario
         );

         v_contador := v_contador + 1;

      EXCEPTION
         WHEN NO_DATA_FOUND THEN
            NULL; --- si no se encuentra empleado, continuar ---
      END;
   END LOOP;

   --- control de transaccion: commit si se procesaron todos los empleados ---
   IF v_contador = v_total_emp THEN
      COMMIT;
   ELSE
      ROLLBACK;
   END IF;

END;
/
SELECT * FROM usuario_clave ORDER BY id_emp;
SELECT * FROM usuario_clave ORDER BY id_emp;

