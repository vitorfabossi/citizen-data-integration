-- Executar uma vez em um schema vazio e descartavel.
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
@@sql/01_stage.sql
@@sql/02_gold.sql
INSERT INTO t_src_prefeitura_cidadao (cpf_prefeitura,nome_cidadao,dt_nasc_pref,sexo_pref)
VALUES ('001','TESTE A','12/31/2000','1');
INSERT INTO t_src_receita_federal (cpf_receita,nome_completo,dt_nascimento,sexo,estado_civil,escolaridade)
VALUES ('001','TESTE A','31/12/2000','M','S','1- MEDIO');
INSERT INTO t_src_prefeitura_cidadao (cpf_prefeitura,nome_cidadao,dt_nasc_pref,sexo_pref)
VALUES ('002','TESTE B','01/02/2000','2');
INSERT INTO t_src_receita_federal (cpf_receita,nome_completo,dt_nascimento,sexo,estado_civil,escolaridade)
VALUES ('002','TESTE B','03/01/2000','F','C','2- SUPERIOR');
@@sql/03_load.sql
@@sql/03_load.sql
@@sql/04_view.sql
DECLARE
    n NUMBER;
    d NUMBER;
    t NUMBER;
BEGIN
    SELECT COUNT(*), COUNT(CASE WHEN fl_divergencia='SIM' AND dt_nascimento IS NULL THEN 1 END)
      INTO n,d FROM t_mdm_cidadao;
    SELECT SUM(qt_cidadaos) INTO t FROM view_qtd_total_fx_etaria_escolaridade;
    IF n<>2 OR d<>1 OR NVL(t,0)<>2 THEN
        RAISE_APPLICATION_ERROR(-20001,'Falha na reconciliacao');
    END IF;
END;
/
SELECT * FROM view_qtd_total_fx_etaria_escolaridade;
