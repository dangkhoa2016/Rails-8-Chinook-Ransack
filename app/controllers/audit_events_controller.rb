class AuditEventsController < ApplicationController
  def index
    authorize AuditEvent
    @users = User.order(:name, :email, :id)
    @actions = AuditEvent.distinct.order(:action).pluck(:action)
    @event_action = filter_value(:event_action)
    @user_id = filter_value(:user_id)
    @date_from = filter_value(:date_from)
    @date_to = filter_value(:date_to)
    @filtered = [@user_id, @event_action, @date_from, @date_to].any?(&:present?)
    from = parse_timestamp(@date_from)
    to = parse_timestamp(@date_to, end_bound: true)
    @invalid_filter ||= (from && to && from >= to)
    @date_from = from.strftime("%Y-%m-%dT%T") if from
    @date_to = (to - 1.second).strftime("%Y-%m-%dT%T") if to
    @invalid_filter ||= @user_id.present? && !@user_id.match?(/\A[1-9][0-9]{0,18}\z/)

    @invalid_filter ||= @event_action.present? && !@actions.include?(@event_action)

    events = AuditEvent.includes(:user).recent
    if @invalid_filter
      events = events.none
    else
      events = events.where(user_id: @user_id) if @user_id.present?
      events = events.where(action: @event_action) if @event_action.present?
      events = events.where(created_at: from..) if from
      events = events.where(created_at: ...to) if to
    end

    @pagy, @events = pagy(:offset, events)
  end

  private

  def filter_value(key)
    value = params[key]
    return value.to_s.strip if value.nil? || value.is_a?(String)

    @invalid_filter = true
    ""
  end

  # Use the application time zone and an exclusive upper bound to include
  # every event within the selected final second, including fractional seconds.
  def parse_timestamp(value, end_bound: false)
    return if value.blank?

    match = /\A(\d{4}-\d{2}-\d{2})(?:T([01]\d|2[0-3]):([0-5]\d)(?::([0-5]\d))?)?\z/.match(value)
    if match
      date = Date.iso8601(match[1])
      if date.year.between?(1, 9998)
        hour, minute, second = match.captures.drop(1).map(&:to_i)
        time = Time.zone.local(date.year, date.month, date.day, hour, minute, second)
        if time.strftime("%Y-%m-%dT%T") == format("%sT%02d:%02d:%02d", match[1], hour, minute, second)
          return time unless end_bound

          return match[2] ? time + 1.second : date.next_day.in_time_zone
        end
      end
    end
    @invalid_filter = true
    nil
  rescue ArgumentError
    @invalid_filter = true
    nil
  end
end
