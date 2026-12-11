class EmployeesController < ApplicationController
  include Filterable
  include Sortable
  before_action :set_employee, only: %i[ show edit update destroy ]
  before_action :authorize_employee

  # GET /employees or /employees.json
  def index
    return export_records(filtered_relation(model_query).order(sorting_params), Employee) if params[:export] == "csv"

    @pagy, @employees = process_filters(model_query)

    if @employees.present?
      customers_count = Customer.count_by_employee_ids(@employees.pluck(:id))
      subordinates_count = Employee.count_by_manager_ids(@employees.pluck(:id))
      @employees.each do |employee|
        employee.customers_count = customers_count[employee.id] || 0
        employee.subordinates_count = subordinates_count[employee.id] || 0
      end
    end

    render_index('table')
  end

  def json_list_for_select_element
    _, employees = pagy(:offset, Employee.ransack(first_name_or_last_name_cont: params[:keyword]).result, limit: lookup_page_size)
    employees = employees.map do |employee|
      { value: employee.id, label: employee.full_name }
    end
    render json: employees
  end

  # GET /employees/1 or /employees/1.json
  def show
  end

  # GET /employees/new
  def new
    @employee = Employee.new
  end

  # GET /employees/1/edit
  def edit
  end

  # POST /employees or /employees.json
  def create
    @employee = Employee.new(employee_params)

    respond_to do |format|
      if save_employee { @employee.save }
        format.html { redirect_to @employee, notice: "Employee was successfully created." }
        format.json { render :show, status: :created, location: @employee }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @employee.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /employees/1 or /employees/1.json
  def update
    respond_to do |format|
      if save_employee { @employee.update(employee_params) }
        format.html { redirect_to @employee, notice: "Employee was successfully updated." }
        format.json { render :show, status: :ok, location: @employee }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @employee.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /employees/1 or /employees/1.json
  def destroy
    return unless destroy_catalog_record(@employee)

    respond_to do |format|
      format.html { redirect_to employees_path, status: :see_other, notice: "Employee was successfully destroyed." }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_employee
      @employee = Employee.find(params[:id])
    end

    def authorize_employee
      authorize(@employee || Employee)
    end

    def save_employee
      yield
    rescue ActiveRecord::InvalidForeignKey
      @employee.errors.add(:reports_to, :invalid)
      false
    end

    # Only allow a list of trusted parameters through.
    def employee_params
      params.require(:employee).permit(:last_name, :first_name, :email, :title, :reports_to, :birth_date, :hire_date, :address, :city, :state, :country, :postal_code, :phone, :fax)
    end
    
    def sortable_columns
      %w[id first_name last_name title email hire_date birth_date city state country created_at updated_at reporting_to customers_count subordinates_count]
    end

    def default_ransack_params
      :first_name_or_last_name_or_address_or_phone_or_email_cont
    end

    def model_query
      if is_sort_by_reporting_to?
        Employee.left_joins(:reporting_to).preload(:reporting_to)
      elsif is_sort_by_customers_count?
        Employee.includes(:reporting_to).left_joins(:customers).group('employees.id')
      elsif is_sort_by_subordinates_count?
        Employee.includes(:reporting_to).left_joins(:subordinates).group('employees.id')
      else
        Employee.includes(:reporting_to)
      end
    end

    def is_sort_by_reporting_to?
      @is_sort_by_reporting_to ||= (sort_column == 'reporting_to')
    end

    def is_sort_by_customers_count?
      @is_sort_by_customers_count ||= (sort_column == 'customers_count')
    end

    def is_sort_by_subordinates_count?
      @is_sort_by_subordinates_count ||= (sort_column == 'subordinates_count')
    end

    def sorting_params
      if is_sort_by_reporting_to?
        {
          'reporting_tos_employees.first_name' => sort_direction,
          'reporting_tos_employees.last_name' => sort_direction
        }
      elsif is_sort_by_customers_count?
        Arel.sql("COUNT(customers.id) #{sort_direction == 'asc' ? 'ASC' : 'DESC'}")
      elsif is_sort_by_subordinates_count?
        Arel.sql("COUNT(subordinates_employees.id) #{sort_direction == 'asc' ? 'ASC' : 'DESC'}")
      else
        super
      end
    end
end
