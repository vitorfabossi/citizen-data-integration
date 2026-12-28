-- ============================================================================
-- ENTREGA FINAL - PESSOA 2
-- PBL FIAP FASE 6 - GUARDIOES DA PAULISTA
--
-- Equipe Guardioes da Paulista (3 integrantes)
-- Base: script_carrega_dados_T_MDM_CIDADAO_v1.sql
-- Integracao: NR_IDADE, NM_FAIXA_ETARIA, NM_SEXO e NM_ESCOLARIDADE
-- ============================================================================
SET SERVEROUTPUT ON SIZE 1000000;

DECLARE
    CURSOR c_seleciona_cidadao_prefeitura IS
        SELECT p.cpf_prefeitura,
               p.nome_cidadao,
               p.dt_nasc_pref,
               p.sexo_pref,
               p.email_pref,
               p.telefone_pref
        FROM t_src_prefeitura_cidadao p;

    v_rec_mdm_cidadao       T_MDM_CIDADAO%ROWTYPE;
    v_rec_mdm_cidadao_vazio T_MDM_CIDADAO%ROWTYPE;
    v_rec_receita            T_SRC_RECEITA_FEDERAL%ROWTYPE;
    v_dt_nasc_pref           DATE := NULL;
    v_dt_referencia          DATE := TRUNC(SYSDATE);
    v_nr_idade_calc          NUMBER := NULL;
    v_total_lidos            NUMBER := 0;
    v_total_inseridos        NUMBER := 0;
    v_total_atualizados      NUMBER := 0;
    v_total_erros            NUMBER := 0;
BEGIN
    FOR r_cidadao_prefeitura IN c_seleciona_cidadao_prefeitura LOOP
        v_rec_mdm_cidadao := v_rec_mdm_cidadao_vazio;
        v_rec_mdm_cidadao.fl_divergencia := 'NAO';
        v_total_lidos := v_total_lidos + 1;

        v_rec_mdm_cidadao.nr_cpf_cidadao := TO_NUMBER(
            REPLACE(REPLACE(r_cidadao_prefeitura.cpf_prefeitura, '.', ''), '-', '')
        );
        v_rec_mdm_cidadao.nr_cpf_cidadao_mascara := r_cidadao_prefeitura.cpf_prefeitura;

        BEGIN
            SELECT *
            INTO v_rec_receita
            FROM t_src_receita_federal
            WHERE cpf_receita = r_cidadao_prefeitura.cpf_prefeitura
              AND ROWNUM = 1;

            v_rec_mdm_cidadao.nm_cidadao := UPPER(TRIM(v_rec_receita.nome_completo));

            IF r_cidadao_prefeitura.nome_cidadao IS NULL
               OR r_cidadao_prefeitura.nome_cidadao <> v_rec_mdm_cidadao.nm_cidadao THEN
                v_rec_mdm_cidadao.fl_divergencia := 'SIM';
                v_rec_mdm_cidadao.ds_divergencia :=
                    v_rec_mdm_cidadao.ds_divergencia ||
                    'Nome do cidadao divergente entre a Receita Federal e a Prefeitura. ';
            END IF;

            IF TRIM(v_rec_receita.dt_nascimento) IS NULL
               OR TRIM(r_cidadao_prefeitura.dt_nasc_pref) IS NULL THEN
                v_rec_mdm_cidadao.dt_nascimento := NULL;
                v_rec_mdm_cidadao.fl_divergencia := 'SIM';
                v_rec_mdm_cidadao.ds_divergencia :=
                    v_rec_mdm_cidadao.ds_divergencia ||
                    'Data de nascimento nao localizada em uma das origens. ';
            ELSE
                BEGIN
                    v_rec_mdm_cidadao.dt_nascimento :=
                        TO_DATE(TRIM(v_rec_receita.dt_nascimento), 'DD/MM/YYYY');
                    v_dt_nasc_pref :=
                        TO_DATE(TRIM(r_cidadao_prefeitura.dt_nasc_pref), 'MM/DD/YYYY');

                    IF v_dt_nasc_pref <> v_rec_mdm_cidadao.dt_nascimento THEN
                        v_rec_mdm_cidadao.dt_nascimento := NULL;
                        v_rec_mdm_cidadao.fl_divergencia := 'SIM';
                        v_rec_mdm_cidadao.ds_divergencia :=
                            v_rec_mdm_cidadao.ds_divergencia ||
                            'Data de nascimento divergente entre a Receita Federal e a Prefeitura. ';
                    END IF;
                EXCEPTION
                    WHEN OTHERS THEN
                        v_rec_mdm_cidadao.dt_nascimento := NULL;
                        v_rec_mdm_cidadao.fl_divergencia := 'SIM';
                        v_rec_mdm_cidadao.ds_divergencia :=
                            v_rec_mdm_cidadao.ds_divergencia ||
                            'Erro na conversao da data de nascimento. ';
                END;
            END IF;

            -- Idade e faixa etaria, conforme as regras da Pessoa 1.
            v_nr_idade_calc := NULL;
            v_rec_mdm_cidadao.nr_idade := NULL;
            v_rec_mdm_cidadao.nm_faixa_etaria := NULL;

            IF v_rec_mdm_cidadao.dt_nascimento IS NOT NULL
               AND v_rec_mdm_cidadao.dt_nascimento <= v_dt_referencia THEN
                v_nr_idade_calc := TRUNC(
                    MONTHS_BETWEEN(v_dt_referencia, v_rec_mdm_cidadao.dt_nascimento) / 12
                );
                IF v_nr_idade_calc BETWEEN 0 AND 130 THEN
                    v_rec_mdm_cidadao.nr_idade := v_nr_idade_calc;
                END IF;
            END IF;

            IF v_rec_mdm_cidadao.nr_idade IS NULL THEN
                v_rec_mdm_cidadao.fl_divergencia := 'SIM';
                v_rec_mdm_cidadao.ds_divergencia :=
                    v_rec_mdm_cidadao.ds_divergencia ||
                    'Idade do cidadao invalida e o conteudo foi gravado como nulo. ';
            ELSIF v_rec_mdm_cidadao.nr_idade <= 2 THEN
                v_rec_mdm_cidadao.nm_faixa_etaria := 'BEBE';
            ELSIF v_rec_mdm_cidadao.nr_idade <= 11 THEN
                v_rec_mdm_cidadao.nm_faixa_etaria := 'CRIANCA';
            ELSIF v_rec_mdm_cidadao.nr_idade <= 17 THEN
                v_rec_mdm_cidadao.nm_faixa_etaria := 'ADOLESCENTE';
            ELSIF v_rec_mdm_cidadao.nr_idade <= 59 THEN
                v_rec_mdm_cidadao.nm_faixa_etaria := 'ADULTO';
            ELSE
                v_rec_mdm_cidadao.nm_faixa_etaria := 'IDOSO';
            END IF;

            IF v_rec_mdm_cidadao.nm_faixa_etaria IS NULL THEN
                v_rec_mdm_cidadao.fl_divergencia := 'SIM';
                v_rec_mdm_cidadao.ds_divergencia :=
                    v_rec_mdm_cidadao.ds_divergencia ||
                    'Faixa etaria invalida e o conteudo foi gravado como nulo. ';
            END IF;

            -- Sexo: a Receita Federal e a origem principal.
            IF UPPER(TRIM(v_rec_receita.sexo)) = 'M' THEN
                v_rec_mdm_cidadao.nm_sexo := 'MASCULINO';
                IF TRIM(r_cidadao_prefeitura.sexo_pref) <> '1' THEN
                    v_rec_mdm_cidadao.fl_divergencia := 'SIM';
                    v_rec_mdm_cidadao.ds_divergencia :=
                        v_rec_mdm_cidadao.ds_divergencia ||
                        'Sexo divergente entre a Receita Federal e a Prefeitura. ';
                END IF;
            ELSIF UPPER(TRIM(v_rec_receita.sexo)) = 'F' THEN
                v_rec_mdm_cidadao.nm_sexo := 'FEMININO';
                IF TRIM(r_cidadao_prefeitura.sexo_pref) <> '2' THEN
                    v_rec_mdm_cidadao.fl_divergencia := 'SIM';
                    v_rec_mdm_cidadao.ds_divergencia :=
                        v_rec_mdm_cidadao.ds_divergencia ||
                        'Sexo divergente entre a Receita Federal e a Prefeitura. ';
                END IF;
            ELSE
                v_rec_mdm_cidadao.nm_sexo := 'NAO_INFORMADO';
                v_rec_mdm_cidadao.fl_divergencia := 'SIM';
                v_rec_mdm_cidadao.ds_divergencia :=
                    v_rec_mdm_cidadao.ds_divergencia ||
                    'Dominio de sexo nao reconhecido, sendo gravado como NAO_INFORMADO. ';
            END IF;

            -- Escolaridade: remove codigo numerico, hifen e espacos iniciais.
            IF TRIM(v_rec_receita.escolaridade) IS NULL THEN
                v_rec_mdm_cidadao.nm_escolaridade := NULL;
            ELSE
                v_rec_mdm_cidadao.nm_escolaridade := REGEXP_REPLACE(
                    UPPER(TRIM(v_rec_receita.escolaridade)),
                    '^[0-9]+-[[:space:]]*',
                    ''
                );
            END IF;

            CASE UPPER(TRIM(v_rec_receita.estado_civil))
                WHEN 'S' THEN v_rec_mdm_cidadao.nm_estado_civil := 'SOLTEIRO';
                WHEN 'C' THEN v_rec_mdm_cidadao.nm_estado_civil := 'CASADO';
                WHEN 'D' THEN v_rec_mdm_cidadao.nm_estado_civil := 'DIVORCIADO';
                WHEN 'V' THEN v_rec_mdm_cidadao.nm_estado_civil := 'VIUVO';
                WHEN 'U' THEN v_rec_mdm_cidadao.nm_estado_civil := 'UNIAO_ESTAVEL';
                ELSE
                    v_rec_mdm_cidadao.nm_estado_civil := 'NAO_INFORMADO';
                    v_rec_mdm_cidadao.fl_divergencia := 'SIM';
                    v_rec_mdm_cidadao.ds_divergencia :=
                        v_rec_mdm_cidadao.ds_divergencia ||
                        'Dominio de estado civil nao reconhecido, sendo gravado como NAO_INFORMADO. ';
            END CASE;

            v_rec_mdm_cidadao.dt_carga := SYSTIMESTAMP;
            v_rec_mdm_cidadao.id_gold_cidadao := SQ_MDM_CIDADAO.NEXTVAL;

            BEGIN
                INSERT INTO T_MDM_CIDADAO (
                    ID_GOLD_CIDADAO,
                    NR_CPF_CIDADAO,
                    NR_CPF_CIDADAO_MASCARA,
                    NM_CIDADAO,
                    DT_NASCIMENTO,
                    NR_IDADE,
                    NM_FAIXA_ETARIA,
                    NM_SEXO,
                    NM_ESCOLARIDADE,
                    NM_ESTADO_CIVIL,
                    DT_CARGA,
                    FL_DIVERGENCIA,
                    DS_DIVERGENCIA
                ) VALUES (
                    v_rec_mdm_cidadao.id_gold_cidadao,
                    v_rec_mdm_cidadao.nr_cpf_cidadao,
                    v_rec_mdm_cidadao.nr_cpf_cidadao_mascara,
                    v_rec_mdm_cidadao.nm_cidadao,
                    v_rec_mdm_cidadao.dt_nascimento,
                    v_rec_mdm_cidadao.nr_idade,
                    v_rec_mdm_cidadao.nm_faixa_etaria,
                    v_rec_mdm_cidadao.nm_sexo,
                    v_rec_mdm_cidadao.nm_escolaridade,
                    v_rec_mdm_cidadao.nm_estado_civil,
                    v_rec_mdm_cidadao.dt_carga,
                    v_rec_mdm_cidadao.fl_divergencia,
                    v_rec_mdm_cidadao.ds_divergencia
                );
                v_total_inseridos := v_total_inseridos + 1;
            EXCEPTION
                WHEN DUP_VAL_ON_INDEX THEN
                    BEGIN
                        UPDATE T_MDM_CIDADAO
                        SET NM_CIDADAO       = v_rec_mdm_cidadao.nm_cidadao,
                            DT_NASCIMENTO    = v_rec_mdm_cidadao.dt_nascimento,
                            NR_IDADE         = v_rec_mdm_cidadao.nr_idade,
                            NM_FAIXA_ETARIA  = v_rec_mdm_cidadao.nm_faixa_etaria,
                            NM_SEXO          = v_rec_mdm_cidadao.nm_sexo,
                            NM_ESCOLARIDADE  = v_rec_mdm_cidadao.nm_escolaridade,
                            NM_ESTADO_CIVIL  = v_rec_mdm_cidadao.nm_estado_civil,
                            DT_CARGA         = v_rec_mdm_cidadao.dt_carga,
                            FL_DIVERGENCIA   = v_rec_mdm_cidadao.fl_divergencia,
                            DS_DIVERGENCIA   = v_rec_mdm_cidadao.ds_divergencia
                        WHERE NR_CPF_CIDADAO = v_rec_mdm_cidadao.nr_cpf_cidadao;
                        v_total_atualizados := v_total_atualizados + 1;
                    EXCEPTION
                        WHEN OTHERS THEN
                            v_total_erros := v_total_erros + 1;
                            DBMS_OUTPUT.PUT_LINE('ERRO no UPDATE: ' || SQLERRM);
                            RAISE;
                    END;
                WHEN OTHERS THEN
                    v_total_erros := v_total_erros + 1;
                    DBMS_OUTPUT.PUT_LINE('ERRO no INSERT: ' || SQLERRM);
                    RAISE;
            END;
        END;
    END LOOP;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('============================================');
    DBMS_OUTPUT.PUT_LINE('RESULTADO DA CARGA V2');
    DBMS_OUTPUT.PUT_LINE('Registros lidos       : ' || v_total_lidos);
    DBMS_OUTPUT.PUT_LINE('Inseridos              : ' || v_total_inseridos);
    DBMS_OUTPUT.PUT_LINE('Atualizados            : ' || v_total_atualizados);
    DBMS_OUTPUT.PUT_LINE('Erros                  : ' || v_total_erros);
    DBMS_OUTPUT.PUT_LINE('============================================');
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ERRO CRITICO COM CARGA INTERROMPIDA: ' || SQLERRM);
        RAISE;
END;
/
