class GenresController < ApplicationController
  include Filterable
  include Sortable
  include HttpCacheable
  before_action :set_genre, only: %i[ show edit update destroy ]
  before_action :authorize_genre

  # GET /genres or /genres.json
  def index
    return export_records(filtered_relation(model_query).order(sorting_params), Genre) if params[:export] == "csv"

    @pagy, @genres = process_filters(model_query)

    if @genres.present?
      tracks_count = Track.count_by_model_ids(:genre, @genres.pluck(:id))
      @genres.each do |genre|
        genre.tracks_count = tracks_count[genre.id] || 0
      end
    end

    render_index
  end

  def json_list_for_select_element
    cache_json_response(Genre, keyword: params[:keyword]) do
      _, genres = pagy(:offset, Genre.ransack(name_cont: params[:keyword]).result, limit: lookup_page_size)
      render json: genres.map { |genre| { value: genre.id, label: genre.name } }
    end
  end

  # GET /genres/1 or /genres/1.json
  def show
    paginate_related(@genre, @genre.tracks.includes(:album, :genre).order(:name, :id))
  end

  # GET /genres/new
  def new
    @genre = Genre.new
  end

  # GET /genres/1/edit
  def edit
  end

  # POST /genres or /genres.json
  def create
    @genre = Genre.new(genre_params)

    respond_to do |format|
      if @genre.save
        format.html { redirect_to @genre, notice: "Genre was successfully created." }
        format.json { render :show, status: :created, location: @genre }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @genre.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /genres/1 or /genres/1.json
  def update
    respond_to do |format|
      if @genre.update(genre_params)
        format.html { redirect_to @genre, notice: "Genre was successfully updated." }
        format.json { render :show, status: :ok, location: @genre }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @genre.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /genres/1 or /genres/1.json
  def destroy
    return unless destroy_catalog_record(@genre)

    respond_to do |format|
      format.html { redirect_to genres_path, status: :see_other, notice: "Genre was successfully destroyed." }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_genre
      @genre = Genre.find(params[:id])
    end

    def authorize_genre
      authorize(@genre || Genre)
    end

    # Only allow a list of trusted parameters through.
    def genre_params
      params.require(:genre).permit(:name)
    end

    def sortable_columns
      %w[id name created_at updated_at tracks_count]
    end

    def default_ransack_params
      :name_cont
    end

    def model_query
      query = Genre
      if is_sort_by_tracks_count?
        query = query.left_joins(:tracks).group('genres.id')
      end

      query
    end

    def is_sort_by_tracks_count?
      @is_sort_by_tracks_count ||= (sort_column == 'tracks_count')
    end

    def sorting_params
      if is_sort_by_tracks_count?
        Arel.sql("COUNT(tracks.id) #{sort_direction == 'asc' ? 'ASC' : 'DESC'}")
      else
        super
      end
    end
end
