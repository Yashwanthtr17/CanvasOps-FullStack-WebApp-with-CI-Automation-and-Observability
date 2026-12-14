-- CanvasOps schema. PostgreSQL runs this file automatically the first time
-- the database volume is created. It is safe to run again on an existing DB.

CREATE TABLE IF NOT EXISTS paintings (
    id SERIAL PRIMARY KEY,
    title VARCHAR(255) NOT NULL CHECK (char_length(btrim(title)) > 0),
    artist VARCHAR(255) NOT NULL CHECK (char_length(btrim(artist)) > 0),
    year INTEGER CHECK (year IS NULL OR (year BETWEEN 0 AND 9999)),
    image_url TEXT,
    description TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- The gallery and API always sort newest first, so this index removes the
-- sort step for the main page query and Grafana's "Recent Paintings" panel.
CREATE INDEX IF NOT EXISTS idx_paintings_created_at
    ON paintings (created_at DESC);
