# frozen_string_literal: true

require 'mcp'

module RedmineMcp
  # A stateless MCP server for one authenticated Redmine request.
  class Server
    PROTOCOL_VERSIONS = MCP::Configuration::SUPPORTED_HANDSHAKE_PROTOCOL_VERSIONS
    SKILLS = MCP::Skill.from_directory(File.expand_path('../../skills', __dir__)).freeze

    INSTRUCTIONS = <<~TEXT.freeze
      MCP server for this Redmine instance. All operations run with the
      permissions of the user who owns the API key, so results are limited to
      what that user can see and do in the web UI.

      Typical workflow: call `whoami` once to confirm authentication, use
      `search` or `list_issues` to locate issues, `get_issue` to read a full
      ticket including comments, and `update_issue`/`create_issue` to write.
      Call `project_metadata` to discover valid trackers, statuses,
      priorities, categories, versions and assignees before writing.
      `update_journal` rewrites an existing comment in place, replacing its
      text instead of adding a new one.
      Relations between issues are reported by `get_issue` in
      `related_issues` and are changed with `link_issues`/`unlink_issues`.
      The repository commits of an issue are reported in `changesets` and are
      changed with `link_changeset`/`unlink_changeset`, which is how a commit
      whose message carries no issue reference gets attached afterwards.
      Issue descriptions and notes use the wiki text formatting reported by
      `whoami` (field `text_formatting`).
    TEXT

    def initialize
      # Redmine tools validate their arguments and report the available choices.
      configuration = MCP::Configuration.new(validate_tool_call_arguments: false)
      capabilities = MCP::Server::Capabilities.new(tools: {}, resources: {}, extensions: MCP::Skill.capability)
      @server = MCP::Server.new(
        name: 'redmine-mcp', title: Setting.app_title, version: Redmine::Plugin.find(:redmine_mcp).version,
        instructions: INSTRUCTIONS, tools: Tools.all, skills: SKILLS,
        configuration: configuration, capabilities: capabilities
      )
    end

    # Accept the abbreviated initialize requests supported by earlier plugin versions.
    def handle(raw_body)
      request = JSON.parse(raw_body, symbolize_names: true)
      Array.wrap(request).each do |message|
        next unless message.is_a?(Hash) && message[:method] == 'initialize'

        params = message[:params] ||= {}
        next unless params.is_a?(Hash)

        params[:protocolVersion] ||= PROTOCOL_VERSIONS.first
        params[:capabilities] ||= {}
        params[:clientInfo] ||= {name: 'unknown', version: 'unknown'}
      end
      @server.handle(request)
    rescue JSON::ParserError, EncodingError
      self.class.parse_error('Parse error')
    end

    # Return a JSON-RPC error for a body that cannot be passed to the MCP server.
    def self.parse_error(message)
      {jsonrpc: '2.0', id: nil, error: {code: -32700, message: message}}
    end
  end
end
