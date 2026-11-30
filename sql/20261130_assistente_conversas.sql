-- Assistente IA (área logada, estilo NotebookLM): conversas, mensagens e fontes.
-- Fontes = documentos enviados pelo usuário (texto extraído), editais do catálogo adicionados
-- à conversa e notas salvas. O backend acessa com service role; as policies cobrem acesso direto.

CREATE TABLE IF NOT EXISTS public.assistente_conversas (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  titulo text NOT NULL DEFAULT 'Nova conversa',
  pesquisa_web boolean NOT NULL DEFAULT false,
  criado_em timestamptz NOT NULL DEFAULT now(),
  atualizado_em timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS assistente_conversas_user_idx
  ON public.assistente_conversas (user_id, atualizado_em DESC);

CREATE TABLE IF NOT EXISTS public.assistente_mensagens (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  conversa_id uuid NOT NULL REFERENCES public.assistente_conversas(id) ON DELETE CASCADE,
  role text NOT NULL CHECK (role IN ('user', 'assistant')),
  content text NOT NULL,
  -- editais sugeridos, resultados da web, fontes citadas, ferramentas usadas
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  criado_em timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS assistente_mensagens_conversa_idx
  ON public.assistente_mensagens (conversa_id, criado_em);

CREATE TABLE IF NOT EXISTS public.assistente_fontes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  conversa_id uuid NOT NULL REFERENCES public.assistente_conversas(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  tipo text NOT NULL CHECK (tipo IN ('upload', 'edital', 'nota')),
  titulo text NOT NULL,
  -- upload: nome do arquivo; edital: id do edital (texto lido de documents na hora)
  arquivo_nome text,
  mime text,
  edital_id uuid,
  -- texto extraído (upload) ou da nota; NULL para edital
  conteudo text,
  caracteres integer NOT NULL DEFAULT 0,
  ativa boolean NOT NULL DEFAULT true,
  criado_em timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS assistente_fontes_conversa_idx
  ON public.assistente_fontes (conversa_id, criado_em);

CREATE UNIQUE INDEX IF NOT EXISTS assistente_fontes_edital_unico
  ON public.assistente_fontes (conversa_id, edital_id)
  WHERE edital_id IS NOT NULL;

ALTER TABLE public.assistente_conversas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.assistente_mensagens ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.assistente_fontes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS assistente_conversas_owner ON public.assistente_conversas;
CREATE POLICY assistente_conversas_owner ON public.assistente_conversas
  FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS assistente_mensagens_owner ON public.assistente_mensagens;
CREATE POLICY assistente_mensagens_owner ON public.assistente_mensagens
  FOR ALL
  USING (EXISTS (
    SELECT 1 FROM public.assistente_conversas c
    WHERE c.id = conversa_id AND c.user_id = auth.uid()
  ))
  WITH CHECK (EXISTS (
    SELECT 1 FROM public.assistente_conversas c
    WHERE c.id = conversa_id AND c.user_id = auth.uid()
  ));

DROP POLICY IF EXISTS assistente_fontes_owner ON public.assistente_fontes;
CREATE POLICY assistente_fontes_owner ON public.assistente_fontes
  FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);
