# Exploring Chinook with Active Record and Ransack

> 🌐 Language / Ngôn ngữ: **English** | [Tiếng Việt](README.vi.md)

[Back to README](../README.md)

These read-only examples replace exploratory console notes. Run them in a seeded local development environment, not against production.

```bash
bin/rails console
```

## Associations and aggregates

Inspect an album and its artist and tracks; aggregate albums by artist.

```ruby
album = Album.first
album.artist
album.tracks.count
album.genres.distinct.count

Album.group(:artist_id).having("COUNT(*) > ?", 5).count
```

## Relational search

Search by album title or related artist name using allowlisted Ransack attributes. Inspect the generated SQL without updating records.

```ruby
Album.ransack(title_cont: "John").result.limit(10).to_a
Album.ransack(artist_name_cont: "John").result.limit(10).to_a
Album.ransack(title_or_artist_name_cont: "ac").result.to_sql
```

See [Album](../app/models/album.rb) and [search services](../app/services/search) for the current allowlists and application filter implementation.

The bundled sample data can be inspected without changing it. Historical scripts that randomized timestamps or deleted local database files are not part of the supported setup workflow.
