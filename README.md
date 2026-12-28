# Cidade Alfa · Integração de cadastros

Como combinar dois cadastros quando as fontes discordam sobre a data de nascimento? Este projeto usa Oracle SQL e PL/SQL para produzir um registro mestre por CPF e sinalizar divergências antes de agregar a população por faixa etária e escolaridade.

## Do cadastro ao indicador

| Etapa | Decisão de qualidade |
| --- | --- |
| [Entrada](sql/01_stage.sql) | Preservar as datas como texto para distinguir mês/dia/ano da Prefeitura e dia/mês/ano da Receita. |
| [Modelo mestre](sql/02_gold.sql) | Impor unicidade ao CPF numérico e à representação textual. |
| [Carga](sql/03_load.sql) | Priorizar o nome da Receita, sinalizar diferenças e deixar nula uma data conflitante. Atualizar o registro ao encontrar uma chave duplicada. |
| [Visão analítica](sql/04_view.sql) | Contar registros por faixa etária e escolaridade, mantendo grupos com valores ausentes. |

## Demonstração em Oracle

Use SQLcl ou SQL*Plus em um esquema vazio e descartável, com permissão para criar tabelas, sequência e visão. A carga faz COMMIT. Na raiz do projeto, execute `@demo.sql` em uma sessão conectada.

O [teste de portfólio](demo.sql) usa dois identificadores fictícios curtos. Ele repete a carga para exercitar a atualização e verifica se permanecem dois registros, um com divergência e data nula, e se a soma da visão é dois. Esses são resultados esperados. A demonstração ainda requer validação em Oracle.

## Limites

A busca exige o mesmo CPF textual nas duas fontes. Sem correspondência, a carga pode ser interrompida. Com múltiplas correspondências, ROWNUM seleciona uma linha sem critério de desempate. A idade depende da data de execução.

## Créditos

FIAP · PBL Fase 6 · Guardiões da Paulista · F., G. e V. Trabalho coletivo. A versão de portfólio reúne os scripts auxiliares e a entrega final, adapta a visão ao esquema atual e acrescenta o teste sintético. Nenhum cadastro de origem acompanha o código.
