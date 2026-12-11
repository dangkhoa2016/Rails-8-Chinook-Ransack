class InvoiceLinesController < ApplicationController
  include Filterable
  include Sortable
  before_action :set_invoice_line, only: %i[ show edit update destroy ]
  before_action :authorize_invoice_line

  # GET /invoice_lines or /invoice_lines.json
  def index
    return export_records(filtered_relation(model_query).order(sorting_params), InvoiceLine) if params[:export] == "csv"

    @pagy, @invoice_lines = process_filters(model_query)
    render_index('table')
  end

  def json_list_for_select_element
    query = params[:keyword].to_s.strip
    if query.match?(/^\d+$/) # search by id
      result = InvoiceLine.includes(:customer).where('CAST(id AS TEXT) LIKE ?', "%#{query}%")
    else
      result = InvoiceLine.includes(:customer).ransack(invoice_customer_first_name_or_invoice_customer_last_name_cont: query).result
    end

    _, invoice_lines = pagy(:offset, result, limit: lookup_page_size)
    invoice_lines = invoice_lines.map do |invoice_line|
      { value: invoice_line.id, label: "ID: #{invoice_line.id} - By: #{invoice_line.invoice&.customer&.full_name}" }
    end
    render json: invoice_lines
  end

  # GET /invoice_lines/1 or /invoice_lines/1.json
  def show
  end

  # GET /invoice_lines/new
  def new
    @invoice_line = InvoiceLine.new
  end

  # GET /invoice_lines/1/edit
  def edit
  end

  # POST /invoice_lines or /invoice_lines.json
  def create
    @invoice_line = InvoiceLine.new(invoice_line_params)

    respond_to do |format|
      if @invoice_line.save
        format.html { redirect_to @invoice_line, notice: "Invoice line was successfully created." }
        format.json { render :show, status: :created, location: @invoice_line }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @invoice_line.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /invoice_lines/1 or /invoice_lines/1.json
  def update
    respond_to do |format|
      if @invoice_line.update(invoice_line_params)
        format.html { redirect_to @invoice_line, notice: "Invoice line was successfully updated." }
        format.json { render :show, status: :ok, location: @invoice_line }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @invoice_line.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /invoice_lines/1 or /invoice_lines/1.json
  def destroy
    return unless destroy_catalog_record(@invoice_line)

    respond_to do |format|
      format.html { redirect_to invoice_lines_path, status: :see_other, notice: "Invoice line was successfully destroyed." }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_invoice_line
      @invoice_line = InvoiceLine.find(params[:id])
    end

    def authorize_invoice_line
      authorize(@invoice_line || InvoiceLine)
    end

    # Only allow a list of trusted parameters through.
    def invoice_line_params
      params.require(:invoice_line).permit(:invoice_id, :track_id, :unit_price, :quantity)
    end


    def sortable_columns
      %w[id invoice_id track_id unit_price quantity created_at updated_at track total_price]
    end

    def default_ransack_params
      :track_name_or_invoice_customer_first_name_or_invoice_customer_last_name_cont
    end

    def model_query
      if is_sort_by_track?
        InvoiceLine.left_joins(:track).preload(track: [{ album: :artist }, :genre, :media_type], invoice: [:customer])
      else
        InvoiceLine.includes(track: [{ album: :artist }, :genre, :media_type], invoice: [:customer])
      end
    end

    def is_sort_by_track?
      @is_sort_by_track ||= (sort_column == 'track')
    end

    def is_sort_by_total_price?
      @is_sort_by_total_price ||= (params[:sort]&.downcase == 'total_price')
    end

    def sorting_params
      if is_sort_by_track?
        {
          'tracks.name' => sort_direction,
        }
      elsif is_sort_by_total_price?
        Arel.sql("unit_price * quantity #{sort_direction == 'asc' ? 'ASC' : 'DESC'}")
      else
        super
      end
    end
end
