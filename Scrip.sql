-- WARNING: This schema is for context only and is not meant to be run.
-- Table order and constraints may not be valid for execution.
-- Base de datos de Supabase extraida

CREATE TABLE public.constitution_version (
  id integer NOT NULL DEFAULT nextval('constitution_version_id_seq'::regclass),
  label text NOT NULL,
  year integer NOT NULL,
  promulgated_on date,
  is_current boolean NOT NULL DEFAULT false,
  notes text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  status text NOT NULL DEFAULT 'publicada'::text CHECK (status = ANY (ARRAY['borrador'::text, 'en_revision'::text, 'publicada'::text, 'archivada'::text])),
  CONSTRAINT constitution_version_pkey PRIMARY KEY (id)
);
CREATE TABLE public.category (
  id integer NOT NULL DEFAULT nextval('category_id_seq'::regclass),
  slug text NOT NULL UNIQUE,
  name text NOT NULL,
  color text,
  display_order integer NOT NULL DEFAULT 0,
  CONSTRAINT category_pkey PRIMARY KEY (id)
);
CREATE TABLE public.titulo (
  id integer NOT NULL DEFAULT nextval('titulo_id_seq'::regclass),
  version_id integer NOT NULL,
  numero_romano text NOT NULL,
  denominacion text NOT NULL,
  display_order integer,
  CONSTRAINT titulo_pkey PRIMARY KEY (id),
  CONSTRAINT titulo_version_id_fkey FOREIGN KEY (version_id) REFERENCES public.constitution_version(id)
);
CREATE TABLE public.capitulo (
  id integer NOT NULL DEFAULT nextval('capitulo_id_seq'::regclass),
  version_id integer NOT NULL,
  titulo_id integer NOT NULL,
  numero_romano text NOT NULL,
  denominacion text NOT NULL,
  display_order integer,
  CONSTRAINT capitulo_pkey PRIMARY KEY (id),
  CONSTRAINT capitulo_version_id_fkey FOREIGN KEY (version_id) REFERENCES public.constitution_version(id),
  CONSTRAINT capitulo_titulo_id_fkey FOREIGN KEY (titulo_id) REFERENCES public.titulo(id)
);
CREATE TABLE public.articulo (
  id integer NOT NULL DEFAULT nextval('articulo_id_seq'::regclass),
  version_id integer NOT NULL,
  capitulo_id integer,
  category_id integer,
  numero integer NOT NULL,
  sumilla text,
  contenido text NOT NULL,
  search_tsv tsvector DEFAULT to_tsvector('spanish'::regconfig, ((COALESCE(sumilla, ''::text) || ' '::text) || COALESCE(contenido, ''::text))),
  embedding USER-DEFINED,
  is_published boolean NOT NULL DEFAULT true,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  titulo_id integer,
  review_status text NOT NULL DEFAULT 'verificado'::text CHECK (review_status = ANY (ARRAY['pendiente'::text, 'verificado'::text, 'observado'::text])),
  reviewer_id uuid,
  reviewed_at timestamp with time zone,
  CONSTRAINT articulo_pkey PRIMARY KEY (id),
  CONSTRAINT articulo_version_id_fkey FOREIGN KEY (version_id) REFERENCES public.constitution_version(id),
  CONSTRAINT articulo_capitulo_id_fkey FOREIGN KEY (capitulo_id) REFERENCES public.capitulo(id),
  CONSTRAINT articulo_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.category(id),
  CONSTRAINT articulo_titulo_id_fkey FOREIGN KEY (titulo_id) REFERENCES public.titulo(id),
  CONSTRAINT articulo_reviewer_id_fkey FOREIGN KEY (reviewer_id) REFERENCES auth.users(id)
);
CREATE TABLE public.consulta_log (
  id bigint NOT NULL DEFAULT nextval('consulta_log_id_seq'::regclass),
  query_text text NOT NULL,
  matched_article_ids ARRAY,
  top_score real,
  result_count integer NOT NULL DEFAULT 0,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT consulta_log_pkey PRIMARY KEY (id)
);
CREATE TABLE public.profile (
  id uuid NOT NULL,
  display_name text,
  role text NOT NULL DEFAULT 'ciudadano'::text CHECK (role = ANY (ARRAY['ciudadano'::text, 'redactor'::text, 'experto'::text, 'editor'::text, 'admin'::text])),
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT profile_pkey PRIMARY KEY (id),
  CONSTRAINT profile_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id)
);
CREATE TABLE public.bookmark (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  user_id uuid NOT NULL,
  articulo_id integer NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT bookmark_pkey PRIMARY KEY (id),
  CONSTRAINT bookmark_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id),
  CONSTRAINT bookmark_articulo_id_fkey FOREIGN KEY (articulo_id) REFERENCES public.articulo(id)
);
CREATE TABLE public.forum_thread (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  articulo_id integer,
  category_id integer,
  author_id uuid NOT NULL,
  titulo text NOT NULL,
  contenido text NOT NULL,
  is_closed boolean NOT NULL DEFAULT false,
  best_post_id bigint,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT forum_thread_pkey PRIMARY KEY (id),
  CONSTRAINT forum_thread_articulo_id_fkey FOREIGN KEY (articulo_id) REFERENCES public.articulo(id),
  CONSTRAINT forum_thread_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.category(id),
  CONSTRAINT forum_thread_author_id_fkey FOREIGN KEY (author_id) REFERENCES auth.users(id),
  CONSTRAINT fk_best_post FOREIGN KEY (best_post_id) REFERENCES public.forum_post(id)
);
CREATE TABLE public.forum_post (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  thread_id bigint NOT NULL,
  author_id uuid NOT NULL,
  contenido text NOT NULL,
  is_verified boolean NOT NULL DEFAULT false,
  verified_by uuid,
  verified_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT forum_post_pkey PRIMARY KEY (id),
  CONSTRAINT forum_post_thread_id_fkey FOREIGN KEY (thread_id) REFERENCES public.forum_thread(id),
  CONSTRAINT forum_post_author_id_fkey FOREIGN KEY (author_id) REFERENCES auth.users(id),
  CONSTRAINT forum_post_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES auth.users(id)
);
CREATE TABLE public.post_vote (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  post_id bigint NOT NULL,
  user_id uuid NOT NULL,
  value smallint NOT NULL CHECK (value = ANY (ARRAY['-1'::integer, 1])),
  CONSTRAINT post_vote_pkey PRIMARY KEY (id),
  CONSTRAINT post_vote_post_id_fkey FOREIGN KEY (post_id) REFERENCES public.forum_post(id),
  CONSTRAINT post_vote_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id)
);
CREATE TABLE public.expert_annotation (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  articulo_id integer NOT NULL,
  author_id uuid NOT NULL,
  contenido text NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT expert_annotation_pkey PRIMARY KEY (id),
  CONSTRAINT expert_annotation_articulo_id_fkey FOREIGN KEY (articulo_id) REFERENCES public.articulo(id),
  CONSTRAINT expert_annotation_author_id_fkey FOREIGN KEY (author_id) REFERENCES auth.users(id)
);
CREATE TABLE public.source_document (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  version_id integer NOT NULL,
  storage_path text NOT NULL,
  original_filename text,
  content_type text,
  size_bytes bigint,
  uploaded_by uuid,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT source_document_pkey PRIMARY KEY (id),
  CONSTRAINT source_document_version_id_fkey FOREIGN KEY (version_id) REFERENCES public.constitution_version(id),
  CONSTRAINT source_document_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES auth.users(id)
);
CREATE TABLE public.ingest_job (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  version_id integer,
  status text NOT NULL DEFAULT 'procesando'::text CHECK (status = ANY (ARRAY['procesando'::text, 'extraido'::text, 'fallido'::text])),
  filename text,
  stats jsonb,
  error text,
  created_by uuid,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT ingest_job_pkey PRIMARY KEY (id),
  CONSTRAINT ingest_job_version_id_fkey FOREIGN KEY (version_id) REFERENCES public.constitution_version(id),
  CONSTRAINT ingest_job_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id)
);
CREATE TABLE public.examen_resultado (
  id integer NOT NULL DEFAULT nextval('examen_resultado_id_seq'::regclass),
  user_id uuid NOT NULL,
  nivel smallint NOT NULL CHECK (nivel = ANY (ARRAY[1, 2, 3])),
  puntaje smallint NOT NULL,
  total smallint NOT NULL DEFAULT 10,
  aprobado boolean NOT NULL,
  completado_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT examen_resultado_pkey PRIMARY KEY (id)
);