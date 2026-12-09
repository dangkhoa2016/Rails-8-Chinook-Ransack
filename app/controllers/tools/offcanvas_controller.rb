module Tools
	class OffcanvasController < ApplicationController
    before_action :skip_authorization_check
		def display_settings
			mode = params[:mode].presence || 'card'
			@model = params[:model].presence || ''
			render partial: 'shared/display_settings', locals: { mode: mode }
		end

		def bulk_actions
			@model = params[:model].to_s.underscore.singularize
			return head :bad_request unless WorkspaceCatalog::RESOURCES.include?(@model.pluralize)

			render partial: 'shared/bulk_actions'
		end
	end
end
