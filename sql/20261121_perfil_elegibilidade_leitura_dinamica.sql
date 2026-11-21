-- Perfil de elegibilidade (campos obrigatórios do perfil pessoal) + leitura dinâmica e público-alvo dos editais.
--
-- profiles: completam o que já existe em curriculum_data (formacao → titulação/ano; areasAtuacaoCnpq → áreas CNPq).
--   uf               UF onde a pessoa atua (editais de FAP são estaduais)
--   tipo_proponente  ict_publica | ict_privada | empresa | startup | osc | sem_vinculo
--   vinculo          servidor_efetivo | clt | temporario | bolsista | aposentado | estudante | socio | sem_vinculo
--   instituicao      nome da instituição/empresa de vínculo
--   palavras_chave   temas de pesquisa/atuação (livres)
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS uf text,
  ADD COLUMN IF NOT EXISTS tipo_proponente text,
  ADD COLUMN IF NOT EXISTS vinculo text,
  ADD COLUMN IF NOT EXISTS instituicao text,
  ADD COLUMN IF NOT EXISTS palavras_chave text[];

-- editais / editais_corretos:
--   leitura_dinamica  { secoes: [{ chave, titulo, conteudo_md }], destaques: {...}, modelo, gerado_em }
--                     resumo no formato "principais pontos" (cronograma, valor por projeto, áreas, público-alvo,
--                     uso dos recursos, pontuação, demais pontos). Gerado por origemlab-backend (sob demanda ou
--                     scripts/gerar-leitura-dinamica.ts).
--   publico_alvo      { tipos_proponente, ufs, titulacao_minima, max_anos_doutorado, exige_vinculo_institucional,
--                       aceita_aposentado, aceita_bolsista, areas_cnpq, publico_especifico, exige_bolsa_pq,
--                       resumo, evidencias }  — usado no match de indicações por perfil. null = não informado.
ALTER TABLE public.editais
  ADD COLUMN IF NOT EXISTS leitura_dinamica jsonb,
  ADD COLUMN IF NOT EXISTS publico_alvo jsonb;

ALTER TABLE public.editais_corretos
  ADD COLUMN IF NOT EXISTS leitura_dinamica jsonb,
  ADD COLUMN IF NOT EXISTS publico_alvo jsonb;

-- Pontos a confirmar no edital (ex.: "Edital exclusivo para mulheres — confirme"), mostrados junto da indicação.
ALTER TABLE public.edital_indicacoes
  ADD COLUMN IF NOT EXISTS alertas text[];
