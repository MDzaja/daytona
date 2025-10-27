# frozen_string_literal: true

Daytona::Sdk.logger.level = :debug
daytona = Daytona::Daytona.new
sandbox = daytona.create

puts '=== First PTY Session: Interactive Command with Exit ==='
pty_session_id = 'interactive-pty-session'

# Create PTY session
handle = sandbox.process.create_pty_session(id: pty_session_id, pty_size: Daytona::PtySize.new(cols: 120, rows: 30))

# Send interactive command
handle.send_input("printf 'Enter your name: ' && read name && printf 'Hello %s\n' \"$name\"\n")

# Wait and respond
sleep(1)
handle.send_input("Alice\n")

handle.resize(Daytona::PtySize.new(cols: 80, rows: 25))

# Send another command
sleep(1)
handle.send_input("ls -la\n")

# Send exit command
sleep(1)
handle.send_input("exit\n")

puts "\nPTY session exited with code: #{handle.exit_code}"
puts "Error: #{handle.error}" if handle.error

puts '=== Second PTY Session: Kill PTY Session ==='

pty_session_id = 'kill-pty-session'

# Create PTY session
handle = sandbox.process.create_pty_session(id: pty_session_id, pty_size: Daytona::PtySize.new(cols: 120, rows: 30))

# Send a long-running command
handle.send_input("while true; do echo \"Running... $(date)\"; sleep 1; done\n")

thread = Thread.new do
  handle.wait(timeout: 10) { |data| pp data }
  sleep(3)
  handle.kill
end

thread.join
puts "PTY session terminated. Exit code: #{handle.exit_code}"
puts "Error: #{handle.error}" if handle.error

# Cleanup
daytona.delete(sandbox)
