module AdministrationHelper
  def administration_permission_groups(keys)
    keys.sort_by { |key| [key.split(".").first, Permission::PUBLIC_KEYS.include?(key) ? 0 : 1, key] }
      .group_by { |key| key.split(".").first }
  end

  def administration_permission_group_label(resource)
    model = WorkspaceCatalog.models[resource]
    model ? workspace_model_label(model) : t("administration.permission_groups.#{resource}")
  end

  def administration_permission_label(key)
    t("administration.operations.#{key.split(".").last}")
  end
  def admin_user_sort_header(search, key, label)
    direction = search.sorts.find { |sort| sort.name == key.to_s }&.dir
    query = workspace_query.except("page").deep_merge("q" => { "s" => "#{key} #{direction == "asc" ? "desc" : "asc"}" })
    render "shared/workspace_sort_header", label: label, direction: direction, path: admin_users_path(query)
  end

end
