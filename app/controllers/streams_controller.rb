class StreamsController < ApplicationController
  def show
    @stream = Stream.find_by!(name: params[:name])
  end
end
