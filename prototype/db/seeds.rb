Dir.chdir(__dir__)
require 'digest'

u1 = User.create!(email: 'admin@ops.local', password: 'Admin123!', name: 'Admin User', role: 'admin')
puts "Created admin: #{u1.email}"
u2 = User.create!(email: 'responder@ops.local', password: 'Responder123!', name: 'Responder User', role: 'responder')
puts "Created responder: #{u2.email}"

r = SuppressionRule.create!(
  name: 'billing-staging-noise',
  source_match: ['billing-api'],
  severity_match: ['warning'],
  environment_match: ['staging'],
  starts_at: '00:00',
  ends_at: '06:00',
  message_contains: 'Known noisy'
)
puts "Created rule: #{r.name}"

puts "Seed complete! Run the app at http://localhost:3000 with ./bin/rails server"
