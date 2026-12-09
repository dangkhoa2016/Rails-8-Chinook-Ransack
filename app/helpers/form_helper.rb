module FormHelper
  def form_field_for(form: nil, record: nil, column: nil)
    unless record && column && form
      return
    end

    content = []
    content << form.label(column, class: 'form-label')

    if respond_to?("render_#{column}_form_field")
      content << send("render_#{column}_form_field", form)
      return content.join.html_safe
    end

    render "shared/form/form_field", form: form, record: record, column: column
  end
end
