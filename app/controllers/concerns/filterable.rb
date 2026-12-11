module Filterable
  extend ActiveSupport::Concern

  included do
    include CsvExportable
    helper_method :filter_service, :sortable_columns
    before_action :load_filters, only: :index
    after_action :audit_filtered_results, only: :index
    
    def render_index(mode = 'card')
      if params[:apply] == '1' && !@audit_partial_request && request.format.html?
        record_filter_event('filter')
        return redirect_to url_for(only_path: true, params: request.query_parameters.except('apply')), status: :see_other
      end

      if request.query_parameters['partial_only'] == 'true'
        request.query_parameters.delete('partial_only')
        render partial: 'shared/index_records', locals: { mode: mode }
      else
        render :index
      end
    end
  end

  def filter_service
    "Search::#{controller_name.classify}".safe_constantize
  end

  def load_filters
    params = request.query_parameters
    @audit_partial_request = params["partial_only"] == "true"
    if params.blank?
      return
    end

    @filters = {}
    if params[:q].is_a?(String) && params[:q].present? && respond_to?(:default_ransack_params, true)
      @filters[default_ransack_params] = params[:q]
    end

    service = filter_service
    return unless service.respond_to?(:get_filters_from_query)

    @filter_list = service.get_filters_from_query(params, view_context)
    if @filter_list.blank?
      return
    end

    filter_params = @filters
    @filter_list.each do |filter|
      field_value = filter[:field_value]
      if filter[:scope_name].present?
        arguments = field_value.is_a?(Hash) ? field_value.values_at(:min_value, :max_value) : [field_value]
        next if arguments.all?(&:nil?)

        (@filter_scopes ||= []) << [filter[:scope_name], arguments]
        next
      end

      predicate = filter[:ransack_field_name]
      next if predicate.blank?

      case filter[:field_type]
      when 'range_date_field'
        start_date, end_date = field_value.values_at(:min_value, :max_value)
        date_conditions = { gteq: start_date, lt: end_date && Date.iso8601(end_date).next_day.iso8601 }.compact
        next if date_conditions.empty?

        if predicate == 'created_at_or_updated_at_between'
          clauses = %w[created_at updated_at].map do |timestamp|
            date_conditions.to_h { |operator, date| ["#{timestamp}_#{operator}", date] }
          end
          filter_params[:g] = [{ m: 'or', g: clauses }]
        else
          name = predicate.delete_suffix('_between')
          filter_params.merge!(date_conditions.to_h { |operator, date| ["#{name}_#{operator}", date] })
        end
        next
      when 'range_number_field'
        name = predicate.delete_suffix('_between')
        min, max = field_value.values_at(:min_value, :max_value)
        filter_params["#{name}_gteq"] = min unless min.nil?
        filter_params["#{name}_lteq"] = max unless max.nil?
        next
      when 'date_field'
        next unless field_value

        if predicate.end_with?('_lteq')
          predicate = "#{predicate.delete_suffix('_lteq')}_lt"
          field_value = Date.iso8601(field_value).next_day.iso8601
        end
        filter_params[predicate] = field_value
        next
      end

      filter_params[predicate] = field_value
    end

    @filters = filter_params
  end

  def paginate_related(parent, relation)
    return unless request.format.html? || request.format.turbo_stream?

    @pagy, @related_records = pagy(:offset, relation, limit: page_size)
    return unless request.format.turbo_stream?
    return render :show, formats: [:html] unless request.query_parameters.key?("page")

    render turbo_stream: turbo_stream.update(helpers.dom_id(parent, :related),
      partial: "shared/workspace_related_records",
      locals: { model: relation.klass, records: @related_records })
  end
  private :paginate_related

  def process_filters(query)
    @workspace_filtered_relation = filtered_relation(query).order(sorting_params)
    pagy(:offset, @workspace_filtered_relation, limit: page_size)
  end

  def filtered_relation(query)
    Array(@filter_scopes).each do |scope, arguments|
      query = query.public_send(scope, *arguments)
    end

    if controller_name == "tracks"
      playlist_ids = Array(request.query_parameters["playlist_id"]).map(&:to_s).select { |id| id.match?(/\A[0-9]+\z/) }
      if playlist_ids.any?
        @workspace_context_filter_keys = %w[playlist_id]
        query = query.where(id: PlaylistTrack.where(playlist_id: playlist_ids).select(:track_id))
      end
    end

    apply_search_predicates(query)
  end

  def sorting_params
    { sort_column => sort_direction }
  end

  def page_size
    (cookies[:per_page].presence || Pagy::OPTIONS[:limit]).to_i
  end

  private

  def audit_filtered_results
    return unless current_user && response.successful?
    return if @audit_partial_request || params[:export] != "csv"

    record_filter_event("export")
  end

  def record_filter_event(action)
    fields = (@filters || {}).keys.map(&:to_s) +
      Array(@filter_scopes).map { |scope, _| scope.to_s } +
      Array(@workspace_context_filter_keys)
    fields.uniq!
    return if action == "filter" && fields.empty?

    AuditEvent.create!(user: current_user, action: action,
      resource_type: WorkspaceCatalog.models.fetch(controller_name).name, resource_id: 0, changed_fields: fields)
  end

  def apply_search_predicates(query)
    query.ransack(@filters || {}).result
  end
end
