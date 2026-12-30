# DerechosPeru — Portal Constitucional del Perú

Plataforma de **Gestión del Conocimiento** que acerca la Constitución Política del Perú a cualquier ciudadano. Permite navegar su estructura, hacer consultas en lenguaje natural con búsqueda semántica, comparar versiones históricas, conversar con un asistente de IA que cita artículos, participar en un foro con expertos y evaluar lo aprendido con exámenes.

> Proyecto del curso *Gestión del Conocimiento* — UTP Lima Sur.

---

## Funcionalidades

| Área | Qué ofrece |
|---|---|
| **Exploración** | Navegación jerárquica Versión → Título → Capítulo → Artículo, marcadores personales (guardados). |
| **Consulta guiada** | Búsqueda semántica en lenguaje natural sobre los artículos (embeddings + pgvector), con entrada por voz. |
| **Chat con IA** | Asistente RAG que responde citando artículos constitucionales (Groq). Requiere iniciar sesión. |
| **Comparador** | Comparación de artículos equivalentes entre versiones constitucionales por similitud semántica. |
| **Historia** | Línea de tiempo de las 12 constituciones del Perú (1823–1993), videos y congresistas constituyentes. |
| **Foro** | Hilos, respuestas, votos, mejor respuesta y respuestas verificadas por expertos. |
| **Anotaciones** | Notas de expertos sobre artículos específicos. |
| **Examen** | Cuestionarios por nivel para evaluar conocimientos. |
| **Ingesta (DMS)** | Carga de constituciones en PDF, extracción automática, revisión artículo por artículo y publicación. |
| **Administración** | Dashboard de analíticas y gestión de usuarios y roles. |
| **Accesibilidad** | Botón flotante de chat con activación por voz (Web Speech API). |

**Roles:** `ciudadano`, `experto`, `editor`, `admin`. El rol se guarda en la tabla `profile` y lo valida el backend en cada petición.

---

## Arquitectura

El diagrama de arquitectura está en [`docs/arquitectura.drawio`](docs/arquitectura.drawio). Puedes abrirlo con [diagrams.net](https://app.diagrams.net) o con la extensión *Draw.io Integration* de VS Code.

La aplicación sigue una arquitectura **cliente–servidor en tres capas**, apoyada en servicios gestionados:

1. **Frontend (SPA Angular).** Interfaz de usuario. Autentica directamente contra **Supabase Auth** con `supabase-js`, obtiene un JWT y lo adjunta en cada llamada al backend mediante un interceptor HTTP.
2. **Backend (API REST FastAPI).** Verifica el JWT de Supabase (JWKS ES256 / HS256), aplica autorización por rol y concentra la lógica de negocio: consulta semántica, chat RAG, comparador, foro, exámenes, analíticas e ingesta de PDF.
3. **Datos (Supabase).** PostgreSQL con la extensión **pgvector** para guardar los embeddings de cada artículo y resolver búsquedas por similitud coseno, más **Storage** para los PDF fuente y **Auth** para identidades.

### Flujo de una consulta con IA (RAG)

```mermaid
sequenceDiagram
    participant U as Usuario
    participant F as Angular
    participant B as FastAPI
    participant E as sentence-transformers
    participant DB as Postgres + pgvector
    participant G as Groq LLM
    U->>F: Pregunta en lenguaje natural
    F->>B: POST /api/... (Bearer JWT)
    B->>E: Embedding de la pregunta (384 dims)
    B->>DB: Artículos más similares (<=>)
    DB-->>B: Top-k artículos
    B->>G: Prompt + artículos como contexto
    G-->>B: Respuesta con citas
    B-->>F: Respuesta + artículos citados
```

### Estructura del repositorio

```
DerechosPeru/
├── BackDerechosPeru/        # API FastAPI
│   ├── app/
│   │   ├── api/routes/      # Endpoints REST (estructura, consulta, foro, ingesta, ...)
│   │   ├── core/            # Configuración, BD async y autenticación JWT
│   │   ├── models/          # Modelos ORM SQLAlchemy
│   │   ├── schemas/         # Esquemas Pydantic
│   │   └── services/        # Lógica: embeddings, chat, comparador, PDF, storage
│   ├── etl/                 # ETL de la Constitución a JSON
│   ├── scripts/             # Carga inicial (seed) de la Constitución
│   ├── sql/                 # Extensiones, esquema, RLS, auth, foro, ingesta
│   ├── tests/
│   └── Dockerfile
├── FrontDerechosPeru/       # SPA Angular 20
│   └── src/app/
│       ├── core/            # Servicios, guards, interceptor, modelos
│       ├── features/        # constitucion, foro, examen, admin, auth
│       └── shared/          # Componentes y pipes reutilizables
├── docs/arquitectura.drawio # Diagrama de arquitectura
└── .github/workflows/       # CI/CD hacia Azure
```

---

## Stack tecnológico

### Frontend
| Tecnología | Uso |
|---|---|
| **Angular 20** | Componentes standalone, lazy loading y guards de ruta; preparado para SSR (`@angular/ssr` + Express). |
| **TypeScript 5.8** · **RxJS 7.8** | Lenguaje y programación reactiva. |
| **SCSS** | Estilos con variables y tipografía propias. |
| **@supabase/supabase-js** | Registro e inicio de sesión (Supabase Auth). |
| **marked** | Renderizado de Markdown en el foro y en el chat. |
| **Web Speech API** | Entrada y lectura por voz (accesibilidad). |
| **Karma + Jasmine** | Pruebas unitarias. |

### Backend
| Tecnología | Uso |
|---|---|
| **Python 3.12** · **FastAPI** · **Uvicorn** | API REST asíncrona. |
| **SQLAlchemy 2 (async)** · **asyncpg** | ORM y driver de PostgreSQL (pooler de Supabase en modo transacción). |
| **pgvector** | Tipo vector y búsqueda por similitud coseno. |
| **Pydantic v2** · **pydantic-settings** | Validación de datos y configuración por variables de entorno. |
| **python-jose** | Verificación de los JWT emitidos por Supabase. |
| **sentence-transformers** (`paraphrase-multilingual-MiniLM-L12-v2`) · **PyTorch CPU** | Embeddings multilingües locales y gratuitos de 384 dimensiones. El proveedor es intercambiable: `local`, `openai` (Azure OpenAI) o `fake` para pruebas. |
| **Groq SDK** (`openai/gpt-oss-120b`) | LLM para el chat constitucional (RAG). |
| **pypdf** · **httpx** · **python-multipart** | Ingesta de PDF, cliente HTTP para Supabase Storage y subida de archivos. |

### Datos e infraestructura
| Tecnología | Uso |
|---|---|
| **Supabase** | PostgreSQL + pgvector, Auth (JWT), Storage (bucket privado `constituciones`) y políticas RLS. |
| **Docker** | Imagen del backend con el modelo de embeddings ya descargado (arranque en frío más rápido). |
| **Azure Container Apps** + **Azure Container Registry** | Hosting del backend. |
| **Azure Static Web Apps** | Hosting del frontend. |
| **GitHub Actions** | CI/CD: cada push a `main` compila y despliega el frontend y el backend. |
| **Google Cloud + Nginx** (rama `gcp`) | Despliegue alternativo: Nginx sirve el frontend y reenvía `/api` al backend en el mismo origen. |

---

## Puesta en marcha local

### Requisitos
- Python 3.12+
- Node.js 20+
- Un proyecto de Supabase (los scripts habilitan las extensiones `vector`, `unaccent` y `pg_trgm`)

### Base de datos
Ejecuta en orden los scripts de [`BackDerechosPeru/sql/`](BackDerechosPeru/sql/) (`01_extensions.sql` … `06_ingesta.sql`) en el editor SQL de Supabase. Después carga la Constitución:

```bash
cd BackDerechosPeru
python -m scripts.seed_constitucion
```

### Backend
```bash
cd BackDerechosPeru
python -m venv .venv
.venv\Scripts\activate          # Windows  (Linux/macOS: source .venv/bin/activate)
pip install -r requirements.txt
copy .env.example .env          # y completa DATABASE_URL, claves de Supabase, GROQ_API_KEY
uvicorn app.main:app --reload
```
La API queda en `http://localhost:8000` y la documentación interactiva en `http://localhost:8000/docs`.

### Frontend
```bash
cd FrontDerechosPeru
npm install
npm start
```
La aplicación queda en `http://localhost:4200`.

### Variables de entorno principales (backend)
| Variable | Descripción |
|---|---|
| `DATABASE_URL` | `postgresql+asyncpg://...@...pooler.supabase.com:6543/postgres` |
| `SUPABASE_URL` / `SUPABASE_JWT_SECRET` | Verificación de JWT. |
| `SUPABASE_SERVICE_ROLE_KEY` | Acceso a Storage (**secreto**, solo en el backend). |
| `SUPABASE_STORAGE_BUCKET` | Bucket de PDF (por defecto `constituciones`). |
| `GROQ_API_KEY` | Clave del LLM para el chat. |
| `EMBEDDING_PROVIDER` / `EMBEDDING_MODEL` / `EMBEDDING_DIM` | Configuración de embeddings. |
| `CORS_ORIGINS` | Orígenes permitidos para el frontend. |

> [!WARNING]
> Nunca subas el archivo `.env` al repositorio: está excluido en `.gitignore`.

---

## Documentación adicional
- [CONTEXTO.md](CONTEXTO.md) · [REQUERIMIENTOS.MD](REQUERIMIENTOS.MD) · [ROLES.md](ROLES.md)
- [RESUMEN_CAPACIDADES.md](RESUMEN_CAPACIDADES.md) · [GESTIONCONOCIMIENTO.md](GESTIONCONOCIMIENTO.md)
- [SPRINT_BACKLOG.md](SPRINT_BACKLOG.md) · [DEPLOY_AZURE.md](DEPLOY_AZURE.md)
- [BackDerechosPeru/README.md](BackDerechosPeru/README.md)
