class SearchController < ApplicationController
  before_action :require_login

  def index
    if params[:folder_id].present? || params[:category_id].present?
      redirect_to notes_search_path(params.permit(:q, :folder_id, :category_id, :page).to_h)
      return
    end
    @query = params[:q].to_s.strip
    @type = params[:type].to_s.presence || "all"
    @page = [[params[:page].to_s.to_i, 1].max, 1_000_000].min
    @results = []
    @total = 0
    if @query.length > 200
      @error = "Use a search term with at most 200 characters."
    elsif @type != "all" && !WorkspaceSearch::TYPES.key?(@type)
      @error = "Choose a valid content type."
    else
      search = WorkspaceSearch.new(current_user, query: @query, type: @type)
      @total = search.total
      @results = search.results(page: @page)
    end
    render :index, status: @error ? :unprocessable_entity : :ok
  end
end
