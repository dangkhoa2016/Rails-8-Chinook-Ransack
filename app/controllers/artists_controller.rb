class ArtistsController < ApplicationController
  include Filterable
  include Sortable
  include HttpCacheable
  before_action :set_artist, only: %i[ show edit update destroy ]
  before_action :authorize_artist

  # GET /artists or /artists.json
  def index
    return export_records(filtered_relation(model_query).order(sorting_params), Artist) if params[:export] == "csv"

    @pagy, @artists = process_filters(model_query)

    if @artists.present?
      albums_count = Album.count_by_artist_ids(@artists.pluck(:id))
      @artists.each do |artist|
        artist.albums_count = albums_count[artist.id] || 0
      end
    end

    render_index
  end

  def json_list_for_select_element
    cache_json_response(Artist, keyword: params[:keyword]) do
      _, artists = pagy(:offset, Artist.ransack(name_cont: params[:keyword]).result, limit: lookup_page_size)
      render json: artists.map { |artist| { value: artist.id, label: artist.name } }
    end
  end

  # GET /artists/1 or /artists/1.json
  def show
    paginate_related(@artist, @artist.albums.includes(:artist).order(:title, :id))
  end

  # GET /artists/new
  def new
    @artist = Artist.new
  end

  # GET /artists/1/edit
  def edit
  end

  # POST /artists or /artists.json
  def create
    @artist = Artist.new(artist_params)

    respond_to do |format|
      if @artist.save
        format.html { redirect_to @artist, notice: "Artist was successfully created." }
        format.json { render :show, status: :created, location: @artist }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @artist.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /artists/1 or /artists/1.json
  def update
    respond_to do |format|
      if @artist.update(artist_params)
        format.html { redirect_to @artist, notice: "Artist was successfully updated." }
        format.json { render :show, status: :ok, location: @artist }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @artist.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /artists/1 or /artists/1.json
  def destroy
    return unless destroy_catalog_record(@artist)

    respond_to do |format|
      format.html { redirect_to artists_path, status: :see_other, notice: "Artist was successfully destroyed." }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_artist
      @artist = Artist.find(params[:id])
    end

    def authorize_artist
      authorize(@artist || Artist)
    end

    # Only allow a list of trusted parameters through.
    def artist_params
      params.require(:artist).permit(:name)
    end
    
    def sortable_columns
      %w[id name created_at updated_at albums_count]
    end

    def default_ransack_params
      :name_cont
    end

    def model_query
      if is_sort_by_albums_count?
        Artist.left_joins(:albums).group('artists.id')
      else
        Artist.includes(:albums)
      end
    end

    def is_sort_by_albums_count?
      @is_sort_by_albums_count ||= (sort_column == 'albums_count')
    end

    def sorting_params
      if is_sort_by_albums_count?
        Arel.sql("COUNT(albums.id) #{sort_direction == 'asc' ? 'ASC' : 'DESC'}")
      else
        super
      end
    end
end
