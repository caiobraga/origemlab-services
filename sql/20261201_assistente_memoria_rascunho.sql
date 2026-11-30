-- Assistente IA, parte 2: memória por usuário, feedback nas respostas, rascunho do projeto
-- dentro da conversa e fontes do tipo projeto (Meus Projetos) e web (página extraída).

ALTER TABLE public.assistente_conversas
  ADD COLUMN IF NOT EXISTS rascunho jsonb;

ALTER TABLE public.assistente_mensagens
  ADD COLUMN IF NOT EXISTS feedback smallint;

ALTER TABLE public.assistente_mensagens
  DROP CONSTRAINT IF EXISTS assistente_mensagens_feedback_check;
ALTER TABLE public.assistente_mensagens
  ADD CONSTRAINT assistente_mensagens_feedback_check CHECK (feedback IS NULL OR feedback IN (-1, 1));

ALTER TABLE public.assistente_fontes
  ADD COLUMN IF NOT EXISTS url text,
  ADD COLUMN IF NOT EXISTS projeto_id uuid;

ALTER TABLE public.assistente_fontes
  DROP CONSTRAINT IF EXISTS assistente_fontes_tipo_check;
ALTER TABLE public.assistente_fontes
  ADD CONSTRAINT assistente_fontes_tipo_check CHECK (tipo IN ('upload', 'edital', 'nota', 'projeto', 'web'));

CREATE UNIQUE INDEX IF NOT EXISTS assistente_fontes_projeto_unico
  ON public.assistente_fontes (conversa_id, projeto_id)
  WHERE projeto_id IS NOT NULL;

-- Fatos que o assistente aprendeu sobre o usuário (preferências, restrições, contexto) e
-- feedback negativo com comentário. Entram no prompt de todas as conversas do usuário.
CREATE TABLE IF NOT EXISTS public.assistente_memoria (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  texto text NOT NULL,
  origem text NOT NULL DEFAULT 'ia' CHECK (origem IN ('ia', 'feedback', 'usuario')),
  conversa_id uuid REFERENCES public.assistente_conversas(id) ON DELETE SET NULL,
  criado_em timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS assistente_memoria_user_idx
  ON public.assistente_memoria (user_id, criado_em DESC);

ALTER TABLE public.assistente_memoria ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS assistente_memoria_owner ON public.assistente_memoria;
CREATE POLICY assistente_memoria_owner ON public.assistente_memoria
  FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);
