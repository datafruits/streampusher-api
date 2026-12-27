class Api::ScheduledShowsController < ApplicationController
  CALENDAR_CACHE = ActiveSupport::Cache::MemoryStore.new(size: 8.megabytes, expires_in: 15.seconds)

  def show
    scheduled_show = @current_radio.scheduled_shows.friendly.find(params[:id])
    if scheduled_show
      render json: scheduled_show, serializer: ScheduledShowSerializer, include: params[:include].map{ |m| m.gsub(/-/, "_")}.join(',')
    else
      render json: { "error": "not found" } , status: 404
    end
  end

  def index
    if params[:term]
      @scheduled_shows = @current_radio.scheduled_shows.
        where.not(show_series_id: nil).
        joins(:show_series).where(show_series: { status: :active }).
        where("title ilike ?", "%#{params[:term]}%").
        order("start_at DESC")
    else
      if params[:start]
        start_at = DateTime.parse(params[:start]).in_time_zone(Time.zone.name)
      else
        start_at = 1.month.ago
      end
      @scheduled_shows = @current_radio.scheduled_shows.
        where.not(show_series_id: nil).
        joins(:show_series).where(show_series: { status: :active }).
        where("start_at >= ? AND end_at <= ?", start_at, params[:end]).
        order("start_at ASC")
    end

    if params[:id]
      @scheduled_shows = @current_radio.scheduled_shows.where("id in (?)", params[:id])
    end

    render json: calendar_json
  end

  private

  def calendar_json
    return serialize_shows if current_user || params[:term] || params[:id]
    return serialize_shows unless [params[:start], params[:end]].all? { |date| /\A\d{4}-\d{2}-\d{2}\z/ === date }

    key = [@current_radio.id, Time.zone.name, params[:start], params[:end]]
    CALENDAR_CACHE.fetch(key) { serialize_shows }
  end

  def serialize_shows
    Fast::ScheduledShowSerializer.new(@scheduled_shows.with_calendar_associations).serializable_hash.to_json
  end
end
