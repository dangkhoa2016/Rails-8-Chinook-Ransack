CREATE TABLE IF NOT EXISTS "artists" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE INDEX "index_artists_on_created_at" ON "artists" ("created_at");
CREATE INDEX "index_artists_on_name" ON "artists" ("name");
CREATE INDEX "index_artists_on_updated_at" ON "artists" ("updated_at");
CREATE TABLE IF NOT EXISTS "employees" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "last_name" varchar, "first_name" varchar, "email" varchar, "title" varchar, "reports_to" integer, "birth_date" date, "hire_date" datetime(6), "address" varchar, "city" varchar, "state" varchar, "country" varchar, "postal_code" varchar, "phone" varchar, "fax" varchar, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_67c3a958c8"
FOREIGN KEY ("reports_to")
  REFERENCES "employees" ("id")
 DEFERRABLE INITIALLY DEFERRED);
CREATE INDEX "index_employees_on_address" ON "employees" ("address");
CREATE INDEX "index_employees_on_birth_date" ON "employees" ("birth_date");
CREATE INDEX "index_employees_on_city" ON "employees" ("city");
CREATE INDEX "index_employees_on_country" ON "employees" ("country");
CREATE INDEX "index_employees_on_created_at" ON "employees" ("created_at");
CREATE INDEX "index_employees_on_email" ON "employees" ("email");
CREATE INDEX "index_employees_on_fax" ON "employees" ("fax");
CREATE INDEX "index_employees_on_first_name" ON "employees" ("first_name");
CREATE INDEX "index_employees_on_hire_date" ON "employees" ("hire_date");
CREATE INDEX "index_employees_on_last_name" ON "employees" ("last_name");
CREATE INDEX "index_employees_on_phone" ON "employees" ("phone");
CREATE INDEX "index_employees_on_postal_code" ON "employees" ("postal_code");
CREATE INDEX "index_employees_on_reports_to_and_hire_date" ON "employees" ("reports_to", "hire_date");
CREATE INDEX "index_employees_on_reports_to" ON "employees" ("reports_to");
CREATE INDEX "index_employees_on_state" ON "employees" ("state");
CREATE INDEX "index_employees_on_title" ON "employees" ("title");
CREATE INDEX "index_employees_on_updated_at" ON "employees" ("updated_at");
CREATE TABLE IF NOT EXISTS "genres" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE INDEX "index_genres_on_created_at" ON "genres" ("created_at");
CREATE INDEX "index_genres_on_name" ON "genres" ("name");
CREATE INDEX "index_genres_on_updated_at" ON "genres" ("updated_at");
CREATE TABLE IF NOT EXISTS "media_types" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE INDEX "index_media_types_on_created_at" ON "media_types" ("created_at");
CREATE INDEX "index_media_types_on_name" ON "media_types" ("name");
CREATE INDEX "index_media_types_on_updated_at" ON "media_types" ("updated_at");
CREATE TABLE IF NOT EXISTS "playlists" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE INDEX "index_playlists_on_created_at" ON "playlists" ("created_at");
CREATE INDEX "index_playlists_on_name" ON "playlists" ("name");
CREATE INDEX "index_playlists_on_updated_at" ON "playlists" ("updated_at");
CREATE TABLE IF NOT EXISTS "albums" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "title" varchar DEFAULT NULL, "artist_id" integer DEFAULT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_124a79559a"
FOREIGN KEY ("artist_id")
  REFERENCES "artists" ("id")
);
CREATE INDEX "index_albums_on_artist_id_and_created_at" ON "albums" ("artist_id", "created_at");
CREATE INDEX "index_albums_on_artist_id" ON "albums" ("artist_id");
CREATE INDEX "index_albums_on_created_at" ON "albums" ("created_at");
CREATE INDEX "index_albums_on_title" ON "albums" ("title");
CREATE INDEX "index_albums_on_updated_at" ON "albums" ("updated_at");
CREATE TABLE IF NOT EXISTS "audit_events" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "user_id" integer DEFAULT NULL, "action" varchar NOT NULL, "resource_type" varchar NOT NULL, "resource_id" integer NOT NULL, "changed_fields" json DEFAULT '[]' NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_d27dff91d1"
FOREIGN KEY ("user_id")
  REFERENCES "users" ("id")
 ON DELETE SET NULL);
CREATE INDEX "index_audit_events_on_resource_type_and_resource_id" ON "audit_events" ("resource_type", "resource_id");
CREATE INDEX "index_audit_events_on_user_id" ON "audit_events" ("user_id");
CREATE TABLE IF NOT EXISTS "customers" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "first_name" varchar DEFAULT NULL, "last_name" varchar DEFAULT NULL, "company" varchar DEFAULT NULL, "address" varchar DEFAULT NULL, "city" varchar DEFAULT NULL, "state" varchar DEFAULT NULL, "country" varchar DEFAULT NULL, "postal_code" varchar DEFAULT NULL, "phone" varchar DEFAULT NULL, "fax" varchar DEFAULT NULL, "email" varchar DEFAULT NULL, "support_rep_id" integer DEFAULT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_a9d80f938f"
FOREIGN KEY ("support_rep_id")
  REFERENCES "employees" ("id")
);
CREATE INDEX "index_customers_on_address" ON "customers" ("address");
CREATE INDEX "index_customers_on_city" ON "customers" ("city");
CREATE INDEX "index_customers_on_company" ON "customers" ("company");
CREATE INDEX "index_customers_on_country" ON "customers" ("country");
CREATE INDEX "index_customers_on_created_at" ON "customers" ("created_at");
CREATE INDEX "index_customers_on_email" ON "customers" ("email");
CREATE INDEX "index_customers_on_fax" ON "customers" ("fax");
CREATE INDEX "index_customers_on_first_name" ON "customers" ("first_name");
CREATE INDEX "index_customers_on_last_name" ON "customers" ("last_name");
CREATE INDEX "index_customers_on_phone" ON "customers" ("phone");
CREATE INDEX "index_customers_on_postal_code" ON "customers" ("postal_code");
CREATE INDEX "index_customers_on_state" ON "customers" ("state");
CREATE INDEX "index_customers_on_support_rep_id" ON "customers" ("support_rep_id");
CREATE INDEX "index_customers_on_updated_at" ON "customers" ("updated_at");
CREATE TABLE IF NOT EXISTS "invoice_lines" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "invoice_id" integer DEFAULT NULL, "track_id" integer DEFAULT NULL, "unit_price" decimal(10,2) DEFAULT NULL, "quantity" integer DEFAULT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_93b334df88"
FOREIGN KEY ("invoice_id")
  REFERENCES "invoices" ("id")
, CONSTRAINT "fk_rails_57733283f0"
FOREIGN KEY ("track_id")
  REFERENCES "tracks" ("id")
);
CREATE INDEX "index_invoice_lines_on_created_at" ON "invoice_lines" ("created_at");
CREATE INDEX "index_invoice_lines_on_invoice_id_and_track_id" ON "invoice_lines" ("invoice_id", "track_id");
CREATE INDEX "index_invoice_lines_on_invoice_id" ON "invoice_lines" ("invoice_id");
CREATE INDEX "index_invoice_lines_on_quantity" ON "invoice_lines" ("quantity");
CREATE INDEX "index_invoice_lines_on_track_id" ON "invoice_lines" ("track_id");
CREATE INDEX "index_invoice_lines_on_unit_price" ON "invoice_lines" ("unit_price");
CREATE INDEX "index_invoice_lines_on_updated_at" ON "invoice_lines" ("updated_at");
CREATE TABLE IF NOT EXISTS "invoices" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "customer_id" integer DEFAULT NULL, "invoice_date" datetime(6) DEFAULT NULL, "billing_address" varchar DEFAULT NULL, "billing_city" varchar DEFAULT NULL, "billing_state" varchar DEFAULT NULL, "billing_country" varchar DEFAULT NULL, "billing_postal_code" varchar DEFAULT NULL, "total" decimal(10,2) DEFAULT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_0d349e632f"
FOREIGN KEY ("customer_id")
  REFERENCES "customers" ("id")
);
CREATE INDEX "index_invoices_on_billing_address" ON "invoices" ("billing_address");
CREATE INDEX "index_invoices_on_billing_city" ON "invoices" ("billing_city");
CREATE INDEX "index_invoices_on_billing_country" ON "invoices" ("billing_country");
CREATE INDEX "index_invoices_on_billing_postal_code" ON "invoices" ("billing_postal_code");
CREATE INDEX "index_invoices_on_billing_state" ON "invoices" ("billing_state");
CREATE INDEX "index_invoices_on_created_at" ON "invoices" ("created_at");
CREATE INDEX "index_invoices_on_customer_id_and_invoice_date" ON "invoices" ("customer_id", "invoice_date");
CREATE INDEX "index_invoices_on_customer_id_and_total" ON "invoices" ("customer_id", "total");
CREATE INDEX "index_invoices_on_customer_id" ON "invoices" ("customer_id");
CREATE INDEX "index_invoices_on_invoice_date" ON "invoices" ("invoice_date");
CREATE INDEX "index_invoices_on_total" ON "invoices" ("total");
CREATE INDEX "index_invoices_on_updated_at" ON "invoices" ("updated_at");
CREATE TABLE IF NOT EXISTS "playlist_tracks" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "playlist_id" integer DEFAULT NULL, "track_id" integer DEFAULT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_2ea000150b"
FOREIGN KEY ("playlist_id")
  REFERENCES "playlists" ("id")
, CONSTRAINT "fk_rails_6de46fb8a2"
FOREIGN KEY ("track_id")
  REFERENCES "tracks" ("id")
);
CREATE INDEX "index_playlist_tracks_on_playlist_id" ON "playlist_tracks" ("playlist_id");
CREATE INDEX "index_playlist_tracks_on_track_id" ON "playlist_tracks" ("track_id");
CREATE TABLE IF NOT EXISTS "saved_views" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "user_id" integer NOT NULL, "name" varchar NOT NULL, "resource" varchar NOT NULL, "query_string" text DEFAULT '' NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_ecb864ffd2"
FOREIGN KEY ("user_id")
  REFERENCES "users" ("id")
 ON DELETE CASCADE);
CREATE INDEX "index_saved_views_on_user_id" ON "saved_views" ("user_id");
CREATE TABLE IF NOT EXISTS "tracks" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "name" varchar DEFAULT NULL, "album_id" integer DEFAULT NULL, "media_type_id" integer DEFAULT NULL, "genre_id" integer DEFAULT NULL, "composer" varchar DEFAULT NULL, "milliseconds" integer DEFAULT NULL, "bytes" integer DEFAULT NULL, "unit_price" decimal(10,2) DEFAULT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_e21e3bd01e"
FOREIGN KEY ("genre_id")
  REFERENCES "genres" ("id")
, CONSTRAINT "fk_rails_7c47d80164"
FOREIGN KEY ("album_id")
  REFERENCES "albums" ("id")
, CONSTRAINT "fk_rails_4da8972617"
FOREIGN KEY ("media_type_id")
  REFERENCES "media_types" ("id")
);
CREATE INDEX "index_tracks_on_album_id_and_genre_id" ON "tracks" ("album_id", "genre_id");
CREATE INDEX "index_tracks_on_album_id_and_media_type_id" ON "tracks" ("album_id", "media_type_id");
CREATE INDEX "index_tracks_on_album_id" ON "tracks" ("album_id");
CREATE INDEX "index_tracks_on_bytes" ON "tracks" ("bytes");
CREATE INDEX "index_tracks_on_composer" ON "tracks" ("composer");
CREATE INDEX "index_tracks_on_created_at" ON "tracks" ("created_at");
CREATE INDEX "index_tracks_on_genre_id" ON "tracks" ("genre_id");
CREATE INDEX "index_tracks_on_media_type_id" ON "tracks" ("media_type_id");
CREATE INDEX "index_tracks_on_milliseconds" ON "tracks" ("milliseconds");
CREATE INDEX "index_tracks_on_name" ON "tracks" ("name");
CREATE INDEX "index_tracks_on_unit_price" ON "tracks" ("unit_price");
CREATE INDEX "index_tracks_on_updated_at" ON "tracks" ("updated_at");
CREATE TABLE IF NOT EXISTS "schema_migrations" ("version" varchar NOT NULL PRIMARY KEY);
CREATE TABLE IF NOT EXISTS "ar_internal_metadata" ("key" varchar NOT NULL PRIMARY KEY, "value" varchar, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_playlist_tracks_on_playlist_id_and_track_id" ON "playlist_tracks" ("playlist_id", "track_id");
CREATE VIRTUAL TABLE track_names_fts USING fts5(
  name, content='tracks', content_rowid='id', tokenize='trigram'
)
/* track_names_fts(name) */;
CREATE TRIGGER index_track_name_after_insert AFTER INSERT ON tracks BEGIN
  INSERT INTO track_names_fts(rowid, name) VALUES (new.id, new.name);
END;
CREATE TRIGGER index_track_name_after_delete AFTER DELETE ON tracks BEGIN
  INSERT INTO track_names_fts(track_names_fts, rowid, name) VALUES ('delete', old.id, old.name);
END;
CREATE TRIGGER index_track_name_after_update AFTER UPDATE OF id, name ON tracks BEGIN
  INSERT INTO track_names_fts(track_names_fts, rowid, name) VALUES ('delete', old.id, old.name);
  INSERT INTO track_names_fts(rowid, name) VALUES (new.id, new.name);
END;
CREATE TABLE IF NOT EXISTS "roles" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "key" varchar NOT NULL, "name" varchar NOT NULL, "description" varchar, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_roles_on_key" ON "roles" ("key");
CREATE TABLE IF NOT EXISTS "permissions" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "key" varchar NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL);
CREATE UNIQUE INDEX "index_permissions_on_key" ON "permissions" ("key");
CREATE TABLE IF NOT EXISTS "role_permissions" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "role_id" integer NOT NULL, "permission_id" integer NOT NULL, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, CONSTRAINT "fk_rails_60126080bd"
FOREIGN KEY ("role_id")
  REFERENCES "roles" ("id")
, CONSTRAINT "fk_rails_439e640a3f"
FOREIGN KEY ("permission_id")
  REFERENCES "permissions" ("id")
);
CREATE INDEX "index_role_permissions_on_role_id" ON "role_permissions" ("role_id");
CREATE INDEX "index_role_permissions_on_permission_id" ON "role_permissions" ("permission_id");
CREATE UNIQUE INDEX "index_role_permissions_on_role_id_and_permission_id" ON "role_permissions" ("role_id", "permission_id");
CREATE TABLE IF NOT EXISTS "users" ("id" integer PRIMARY KEY AUTOINCREMENT NOT NULL, "email" varchar DEFAULT '' NOT NULL, "encrypted_password" varchar DEFAULT '' NOT NULL, "reset_password_token" varchar, "reset_password_sent_at" datetime(6), "remember_created_at" datetime(6), "sign_in_count" integer DEFAULT 0 NOT NULL, "current_sign_in_at" datetime(6), "last_sign_in_at" datetime(6), "current_sign_in_ip" varchar, "last_sign_in_ip" varchar, "failed_attempts" integer DEFAULT 0 NOT NULL, "unlock_token" varchar, "locked_at" datetime(6), "role" varchar DEFAULT 'user' NOT NULL, "name" varchar, "created_at" datetime(6) NOT NULL, "updated_at" datetime(6) NOT NULL, "session_revision" varchar DEFAULT '' NOT NULL, CONSTRAINT "fk_rails_b75cce3e9e"
FOREIGN KEY ("role")
  REFERENCES "roles" ("key")
);
CREATE UNIQUE INDEX "index_users_on_email" ON "users" ("email");
CREATE UNIQUE INDEX "index_users_on_reset_password_token" ON "users" ("reset_password_token");
CREATE INDEX "index_users_on_role" ON "users" ("role");
CREATE UNIQUE INDEX "index_users_on_unlock_token" ON "users" ("unlock_token");
INSERT INTO "schema_migrations" (version) VALUES
('20261216000000'),
('20261213000000'),
('20261212000001'),
('20261212000000'),
('20261211000200'),
('20261211000100'),
('20261211000000'),
('20260416092645'),
('20260416000001'),
('20250105095242'),
('20241124135732');
