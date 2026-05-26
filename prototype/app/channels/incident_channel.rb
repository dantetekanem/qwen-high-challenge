class IncidentChannel < ApplicationCable::Channel
  def subscribed
    stream_from 'incidents'
  end

  def unsubscribed
  end

  def receive(data)
  end
end
