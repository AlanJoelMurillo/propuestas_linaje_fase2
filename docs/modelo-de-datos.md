# Modelo de datos · Linaje Bendito

La aplicación **solo muestra información**: describe *qué es la iglesia*. Por eso el modelo
gira alrededor de la identidad de la iglesia y de lo que ofrece (campus, reuniones,
ministerios, liderazgo, eventos y predicaciones). **No** es un sistema de gestión de miembros
(sin padrón, diezmos ni asistencias).

Las capas, en orden de importancia:

1. **Base de datos** (este documento + [`db/schema.sql`](../db/schema.sql)): el modelo de la iglesia.
2. **Backend**: un panel/API para crear y editar estas tablas (CRUD) con login de `usuario_admin`.
3. **Frontend**: solo lee registros con `estado = 'publicado'` y los presenta.

## Diagrama entidad-relación

```mermaid
erDiagram
    IGLESIA ||--o{ RED_SOCIAL : "redes generales"
    CAMPUS  ||--o{ RED_SOCIAL : "redes del campus"
    CAMPUS  ||--o{ HORARIO_REUNION : tiene
    TIPO_REUNION ||--o{ HORARIO_REUNION : clasifica
    MINISTERIO |o--o{ HORARIO_REUNION : "organiza (opcional)"
    MINISTERIO ||--o{ MINISTERIO_CAMPUS : "opera en"
    CAMPUS     ||--o{ MINISTERIO_CAMPUS : alberga
    PERSONA    ||--o{ CARGO : ocupa
    CAMPUS     |o--o{ CARGO : "ámbito"
    MINISTERIO |o--o{ CARGO : "ámbito"
    CAMPUS     |o--o{ EVENTO : "sede"
    MINISTERIO |o--o{ EVENTO : organiza
    SERIE      |o--o{ PREDICACION : agrupa
    PERSONA    |o--o{ PREDICACION : predica
    CAMPUS     |o--o{ PREDICACION : "se predicó en"

    IGLESIA { text nombre text lema text mision text vision text historia }
    CREENCIA { text titulo text descripcion text citas_biblicas int orden }
    VALOR { text titulo text descripcion int orden }
    CAMPUS { text nombre text slug text direccion bool es_principal }
    HORARIO_REUNION { int dia_semana time hora_inicio enum modalidad }
    PERSONA { text nombre text slug text biografia text foto_url }
    CARGO { text titulo date desde date hasta }
    MINISTERIO { text nombre text slug text publico_objetivo }
    EVENTO { text titulo timestamptz inicia_en text url_registro bool destacado }
    SERIE { text titulo date fecha_inicio }
    PREDICACION { text titulo date fecha text pasaje_biblico text video_url }
    USUARIO_ADMIN { text email text password_hash enum rol }
```

## Entidades

| Bloque | Tabla | Qué representa | Sección de la web |
|---|---|---|---|
| Identidad | `iglesia` | Fila única: nombre, lema, misión, visión, historia, contacto general | Inicio / Nosotros |
| | `creencia` | Declaración de fe, punto por punto, con citas bíblicas | Nosotros → Creemos |
| | `valor` | Cultura / valores de la iglesia | Nosotros |
| Campus | `campus` | Cada sede física (dirección, mapa, contacto). Solo una puede ser principal | Campus |
| | `tipo_reunion` | Catálogo: culto dominical, oración, jóvenes… | — |
| | `horario_reunion` | Horario semanal recurrente de un campus (día, hora, presencial/en línea) | Culto |
| Liderazgo | `persona` | Personas visibles públicamente: pastores, líderes, predicadores | Liderazgo |
| | `cargo` | Qué cargo ocupa una persona y en qué ámbito (iglesia, campus o ministerio) | Liderazgo / Ministerio |
| Ministerios | `ministerio` | Áreas de servicio y comunidad (alabanza, niños, jóvenes…) | Ministerios |
| | `ministerio_campus` | En qué campus funciona cada ministerio (N:M) | Ministerios |
| Agenda | `evento` | Actividades con fecha concreta (a diferencia del horario recurrente) | Eventos |
| Enseñanza | `serie`, `predicacion` | Prédicas agrupadas en series, con video/audio y pasaje | Mensajes |
| Contacto | `red_social` | Redes de la iglesia (`campus_id` NULL) o de un campus | Contacto / pie de página |
| Backend | `usuario_admin` | Quién puede editar el contenido (no es parte del dominio) | Panel |

## Decisiones de diseño

- **Horario ≠ evento.** El culto de cada domingo es un `horario_reunion` (se repite); un
  retiro o una conferencia es un `evento` (tiene fecha). Así no hay que crear 52 eventos al año.
- **`cargo` separa persona de rol.** Una persona puede ser pastor de un campus y líder de un
  ministerio a la vez, y se conserva el historial con `desde`/`hasta`.
- **`estado` (borrador / publicado / archivado)** en todo lo editable: el backend prepara
  contenido sin que aparezca en la web hasta publicarlo.
- **`slug`** en lo que tiene página propia (`/ministerios/jovenes`), para URLs legibles.
- **`orden`** para que el editor decida el orden de aparición sin depender del alfabeto o del id.
- **Imágenes como URL** (`*_url`). Si luego se suben archivos desde el panel, se puede añadir una
  tabla `medio` sin cambiar el resto del modelo.
- **Sin datos personales de miembros.** `persona` guarda solo lo que se publica; el formulario de
  contacto, si se añade, sería una tabla aparte de solo escritura para el backend.

## Probar el esquema

```bash
createdb linaje && psql -d linaje -f db/schema.sql -f db/seed.sql
```

## Preguntas abiertas

- ¿Hay o habrá **más de un campus**? Si siempre será uno, `campus` se simplifica mucho.
- ¿Se publican **predicaciones** (YouTube/podcast) o basta con el enlace al canal?
- ¿El sitio será **bilingüe**? Habría que añadir traducciones a los textos.
- ¿Hace falta **formulario de contacto / peticiones de oración** guardado en la base?
