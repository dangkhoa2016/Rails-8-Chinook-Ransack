class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    @user = user
    @record = record
  end

  # All signed-in roles retain catalog and store read access.
  def index? = true
  def show? = true
  def new? = create?
  def create? = permitted?(:create)
  def edit? = update?
  def update? = permitted?(:update)
  def destroy? = permitted?(:destroy)
  def bulk_update? = permitted?(:bulk_update)
  def bulk_destroy? = permitted?(:bulk_destroy)
  def json_list_for_select_element? = true

  private

  def permitted?(action)
    model = record.is_a?(Class) ? record : record.class
    user.has_permission?("#{model.model_name.plural}.#{action}")
  end


  class Scope
    def initialize(user, scope)
      @user = user
      @scope = scope
    end

    def resolve
      @scope.all
    end

    private

    attr_reader :user, :scope
  end
end
