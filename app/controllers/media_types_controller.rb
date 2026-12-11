class MediaTypesController < ApplicationController
  include Filterable
  include Sortable
  include HttpCacheable
  before_action :set_media_type, only: %i[ show edit update destroy ]
  before_action :authorize_media_type

  # GET /media_types or /media_types.json
  def index
    return export_records(filtered_relation(model_query).order(sorting_params), MediaType) if params[:export] == "csv"

    @pagy, @media_types = process_filters(model_query)

    if @media_types.present?
      tracks_count = Track.count_by_model_ids(:media_type, @media_types.pluck(:id))
      @media_types.each do |media_type|
        media_type.tracks_count = tracks_count[media_type.id] || 0
      end
    end

    render_index
  end

  def json_list_for_select_element
    cache_json_response(MediaType, keyword: params[:keyword]) do
      _, media_types = pagy(:offset, MediaType.ransack(name_cont: params[:keyword]).result, limit: lookup_page_size)
      render json: media_types.map { |media_type| { value: media_type.id, label: media_type.name } }
    end
  end

  # GET /media_types/1 or /media_types/1.json
  def show
    paginate_related(@media_type, @media_type.tracks.includes(:album, :genre).order(:name, :id))
  end

  # GET /media_types/new
  def new
    @media_type = MediaType.new
  end

  # GET /media_types/1/edit
  def edit
  end

  # POST /media_types or /media_types.json
  def create
    @media_type = MediaType.new(media_type_params)

    respond_to do |format|
      if @media_type.save
        format.html { redirect_to @media_type, notice: "Media type was successfully created." }
        format.json { render :show, status: :created, location: @media_type }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @media_type.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /media_types/1 or /media_types/1.json
  def update
    respond_to do |format|
      if @media_type.update(media_type_params)
        format.html { redirect_to @media_type, notice: "Media type was successfully updated." }
        format.json { render :show, status: :ok, location: @media_type }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @media_type.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /media_types/1 or /media_types/1.json
  def destroy
    return unless destroy_catalog_record(@media_type)

    respond_to do |format|
      format.html { redirect_to media_types_path, status: :see_other, notice: "Media type was successfully destroyed." }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_media_type
      @media_type = MediaType.find(params[:id])
    end

    def authorize_media_type
      authorize(@media_type || MediaType)
    end

    # Only allow a list of trusted parameters through.
    def media_type_params
      params.require(:media_type).permit(:name)
    end

    def sortable_columns
      %w[id name created_at updated_at tracks_count]
    end

    def default_ransack_params
      :name_cont
    end

    def model_query
      query = MediaType
      if is_sort_by_tracks_count?
        query = query.left_joins(:tracks).group('media_types.id')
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
