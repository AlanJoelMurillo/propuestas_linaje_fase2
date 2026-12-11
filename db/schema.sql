-- =====================================================================
--  Linaje Bendito · Modelo de datos (PostgreSQL 14+)
--  Dominio: "qué es la iglesia" — información pública que muestra la web.
--  Ver docs/modelo-de-datos.md para la explicación de cada entidad.
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
-- Tipos enumerados
-- ---------------------------------------------------------------------
CREATE TYPE estado_publicacion AS ENUM ('borrador', 'publicado', 'archivado');
CREATE TYPE modalidad_reunion  AS ENUM ('presencial', 'en_linea', 'hibrida');
CREATE TYPE tipo_red           AS ENUM ('facebook', 'instagram', 'youtube', 'tiktok',
                                        'x', 'whatsapp', 'spotify', 'sitio_web', 'otro');
CREATE TYPE rol_admin          AS ENUM ('administrador', 'editor');

-- Mantiene actualizado_en en cada UPDATE
CREATE FUNCTION tocar_actualizado_en() RETURNS trigger AS $$
BEGIN
  NEW.actualizado_en := now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- =====================================================================
-- 1. IDENTIDAD DE LA IGLESIA
-- =====================================================================

-- Una sola fila: los datos institucionales.
CREATE TABLE iglesia (
  id              smallint PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  nombre          text        NOT NULL,
  lema            text,
  mision          text,
  vision          text,
  historia        text,
  fecha_fundacion date,
  logo_url        text,
  video_bienvenida_url text,
  email_contacto  text,
  telefono_contacto text,
  actualizado_en  timestamptz NOT NULL DEFAULT now()
);

-- Declaración de fe: "en qué creemos".
CREATE TABLE creencia (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  titulo         text        NOT NULL,
  descripcion    text        NOT NULL,
  citas_biblicas text,                       -- p. ej. "Juan 3:16; Romanos 10:9"
  orden          int         NOT NULL DEFAULT 0,
  estado         estado_publicacion NOT NULL DEFAULT 'borrador',
  creado_en      timestamptz NOT NULL DEFAULT now(),
  actualizado_en timestamptz NOT NULL DEFAULT now()
);

-- Valores / cultura: "cómo vivimos".
CREATE TABLE valor (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  titulo         text        NOT NULL,
  descripcion    text        NOT NULL,
  icono          text,
  orden          int         NOT NULL DEFAULT 0,
  estado         estado_publicacion NOT NULL DEFAULT 'borrador',
  creado_en      timestamptz NOT NULL DEFAULT now(),
  actualizado_en timestamptz NOT NULL DEFAULT now()
);

-- =====================================================================
-- 2. CAMPUS Y REUNIONES
-- =====================================================================

CREATE TABLE campus (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nombre         text        NOT NULL,
  slug           text        NOT NULL UNIQUE,
  descripcion    text,
  direccion      text,
  ciudad         text,
  estado_region  text,
  pais           text,
  codigo_postal  text,
  latitud        numeric(9,6),
  longitud       numeric(9,6),
  telefono       text,
  email          text,
  imagen_url     text,
  es_principal   boolean     NOT NULL DEFAULT false,
  orden          int         NOT NULL DEFAULT 0,
  estado         estado_publicacion NOT NULL DEFAULT 'borrador',
  creado_en      timestamptz NOT NULL DEFAULT now(),
  actualizado_en timestamptz NOT NULL DEFAULT now()
);
-- Solo un campus principal.
CREATE UNIQUE INDEX campus_un_principal ON campus (es_principal) WHERE es_principal;

-- Catálogo: Culto dominical, Oración, Jóvenes, Estudio bíblico...
CREATE TABLE tipo_reunion (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nombre      text NOT NULL UNIQUE,
  descripcion text
);

-- Horario semanal recurrente de cada campus ("Culto").
CREATE TABLE horario_reunion (
  id               bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  campus_id        bigint   NOT NULL REFERENCES campus(id) ON DELETE CASCADE,
  tipo_reunion_id  bigint   NOT NULL REFERENCES tipo_reunion(id),
  ministerio_id    bigint,  -- FK añadida tras crear ministerio
  dia_semana       smallint NOT NULL CHECK (dia_semana BETWEEN 1 AND 7), -- ISO: 1 = lunes
  hora_inicio      time     NOT NULL,
  hora_fin         time,
  modalidad        modalidad_reunion NOT NULL DEFAULT 'presencial',
  url_transmision  text,
  notas            text,
  activo           boolean  NOT NULL DEFAULT true,
  CHECK (hora_fin IS NULL OR hora_fin > hora_inicio)
);
CREATE INDEX ON horario_reunion (campus_id, dia_semana);

-- =====================================================================
-- 3. PERSONAS Y LIDERAZGO
-- =====================================================================

-- Solo personas que se muestran públicamente (pastores, líderes, predicadores).
-- NO es un padrón de miembros.
CREATE TABLE persona (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nombre         text NOT NULL,
  apellidos      text,
  slug           text NOT NULL UNIQUE,
  biografia      text,
  foto_url       text,
  email_publico  text,
  estado         estado_publicacion NOT NULL DEFAULT 'borrador',
  creado_en      timestamptz NOT NULL DEFAULT now(),
  actualizado_en timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE ministerio (
  id               bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nombre           text NOT NULL,
  slug             text NOT NULL UNIQUE,
  resumen          text,                    -- texto corto para tarjetas
  descripcion      text,
  publico_objetivo text,                    -- "Niños de 3 a 11 años", "Matrimonios"...
  imagen_url       text,
  orden            int  NOT NULL DEFAULT 0,
  estado           estado_publicacion NOT NULL DEFAULT 'borrador',
  creado_en        timestamptz NOT NULL DEFAULT now(),
  actualizado_en   timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE horario_reunion
  ADD FOREIGN KEY (ministerio_id) REFERENCES ministerio(id) ON DELETE SET NULL;

-- En qué campus opera cada ministerio (N:M).
CREATE TABLE ministerio_campus (
  ministerio_id bigint NOT NULL REFERENCES ministerio(id) ON DELETE CASCADE,
  campus_id     bigint NOT NULL REFERENCES campus(id)     ON DELETE CASCADE,
  PRIMARY KEY (ministerio_id, campus_id)
);

-- Cargo que ocupa una persona. El ámbito es la iglesia entera,
-- un campus o un ministerio (como mucho uno de los dos).
CREATE TABLE cargo (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  persona_id     bigint NOT NULL REFERENCES persona(id) ON DELETE CASCADE,
  titulo         text   NOT NULL,          -- "Pastor principal", "Líder de jóvenes"
  campus_id      bigint REFERENCES campus(id)     ON DELETE CASCADE,
  ministerio_id  bigint REFERENCES ministerio(id) ON DELETE CASCADE,
  orden          int    NOT NULL DEFAULT 0,
  desde          date,
  hasta          date,                     -- NULL = vigente
  CHECK (campus_id IS NULL OR ministerio_id IS NULL),
  CHECK (hasta IS NULL OR desde IS NULL OR hasta >= desde)
);
CREATE INDEX ON cargo (persona_id);
CREATE INDEX ON cargo (campus_id);
CREATE INDEX ON cargo (ministerio_id);

-- =====================================================================
-- 4. EVENTOS
-- =====================================================================

CREATE TABLE evento (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  titulo         text        NOT NULL,
  slug           text        NOT NULL UNIQUE,
  resumen        text,
  descripcion    text,
  inicia_en      timestamptz NOT NULL,
  termina_en     timestamptz,
  todo_el_dia    boolean     NOT NULL DEFAULT false,
  campus_id      bigint REFERENCES campus(id)     ON DELETE SET NULL, -- NULL = toda la iglesia
  ministerio_id  bigint REFERENCES ministerio(id) ON DELETE SET NULL,
  lugar          text,                     -- si no es en un campus
  modalidad      modalidad_reunion NOT NULL DEFAULT 'presencial',
  url_registro   text,
  imagen_url     text,
  destacado      boolean     NOT NULL DEFAULT false,
  estado         estado_publicacion NOT NULL DEFAULT 'borrador',
  creado_en      timestamptz NOT NULL DEFAULT now(),
  actualizado_en timestamptz NOT NULL DEFAULT now(),
  CHECK (termina_en IS NULL OR termina_en >= inicia_en)
);
CREATE INDEX ON evento (inicia_en) WHERE estado = 'publicado';

-- =====================================================================
-- 5. PREDICACIONES
-- =====================================================================

CREATE TABLE serie (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  titulo         text NOT NULL,
  slug           text NOT NULL UNIQUE,
  descripcion    text,
  imagen_url     text,
  fecha_inicio   date,
  fecha_fin      date,
  estado         estado_publicacion NOT NULL DEFAULT 'borrador',
  creado_en      timestamptz NOT NULL DEFAULT now(),
  actualizado_en timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE predicacion (
  id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  titulo          text NOT NULL,
  slug            text NOT NULL UNIQUE,
  fecha           date NOT NULL,
  serie_id        bigint REFERENCES serie(id)   ON DELETE SET NULL,
  predicador_id   bigint REFERENCES persona(id) ON DELETE SET NULL,
  predicador_invitado text,               -- si no está en "persona"
  campus_id       bigint REFERENCES campus(id)  ON DELETE SET NULL,
  pasaje_biblico  text,                   -- "Efesios 2:1-10"
  resumen         text,
  video_url       text,
  audio_url       text,
  imagen_url      text,
  estado          estado_publicacion NOT NULL DEFAULT 'borrador',
  creado_en       timestamptz NOT NULL DEFAULT now(),
  actualizado_en  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ON predicacion (fecha DESC) WHERE estado = 'publicado';
CREATE INDEX ON predicacion (serie_id);

-- =====================================================================
-- 6. CONTACTO Y REDES
-- =====================================================================

-- Redes de la iglesia (campus_id NULL) o de un campus concreto.
CREATE TABLE red_social (
  id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  campus_id bigint REFERENCES campus(id) ON DELETE CASCADE,
  tipo      tipo_red NOT NULL,
  url       text     NOT NULL,
  orden     int      NOT NULL DEFAULT 0
);

-- =====================================================================
-- 7. ADMINISTRACIÓN (backend; no es parte del dominio público)
-- =====================================================================

CREATE TABLE usuario_admin (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nombre         text NOT NULL,
  email          text NOT NULL UNIQUE,
  password_hash  text NOT NULL,
  rol            rol_admin NOT NULL DEFAULT 'editor',
  activo         boolean   NOT NULL DEFAULT true,
  ultimo_acceso  timestamptz,
  creado_en      timestamptz NOT NULL DEFAULT now(),
  actualizado_en timestamptz NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------
-- Triggers de actualizado_en
-- ---------------------------------------------------------------------
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['iglesia','creencia','valor','campus','persona','ministerio',
                           'evento','serie','predicacion','usuario_admin']
  LOOP
    EXECUTE format('CREATE TRIGGER %I_actualizado BEFORE UPDATE ON %I
                    FOR EACH ROW EXECUTE FUNCTION tocar_actualizado_en()', t, t);
  END LOOP;
END $$;

COMMIT;
