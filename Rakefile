require 'json'
require 'time'
require "./lib/plugin-directory-utils"
require "./lib/plugin-recency"

GITHUB_AUTH_TOKEN = ENV['GITHUB_TOKEN']

def title_for plugin
  title = plugin['title'] || plugin['name']
  return titlefy(title)
end

def fix_plugin_title plugin
  if (plugin['name'] == plugin['title'] && !(IGNORE.include? plugin['title'])) || plugin['title'] == nil
    plugin['title'] = titlefy(plugin['name'])
  end
end

def get_plugins_from_json
  data = IO.read('plugins.json')
  data.force_encoding('utf-8')
  JSON.parse(data)
end

def save_plugins plugins
  IO.write('plugins.json', JSON.pretty_generate(plugins))
end

def github_plugins
  get_plugins_from_json.select { |plugin| plugin['owner'] && plugin['name'] }
end

# Keep in sync with the cutoff on https://www.sketch.com/plugins/
LISTING_CUTOFF = Time.utc(2020, 1, 1)

def listed? plugin
  plugin['lastUpdated'] && Time.parse(plugin['lastUpdated']) > LISTING_CUTOFF
end

def readme_line plugin
  name   = plugin['name']
  owner  = plugin['owner']
  author = plugin['author'] || owner
  url    = plugin['homepage'] || "https://github.com/#{owner.downcase}/#{name.downcase}"
  desc   = (plugin['description'] || "").strip

  "- [#{title_for plugin}](#{url}), by #{author}:#{" #{desc}" unless desc.empty?}\n"
end

desc "Clones all repositories to the 'clones' folder"
task :clone do
  mkdir_p "clones"
  github_plugins.each do |plugin|
    repo = "#{plugin['owner']}/#{plugin['name']}"
    system("git", "clone", "https://github.com/#{repo}", "clones/#{repo.sub('/', '-')}")
  end
end

desc "Updates all clones in the 'clones' folder"
task :update do
  mkdir_p "clones"
  github_plugins.each do |plugin|
    repo   = "#{plugin['owner']}/#{plugin['name']}"
    folder = "clones/#{repo.sub('/', '-')}"

    if File.directory? folder
      puts "Updating #{repo} to latest version"
      system("git", "-C", folder, "pull", "--rebase")
    else
      puts "Cloning #{repo} to latest version"
      system("git", "clone", "https://github.com/#{repo}", folder)
    end
  end
end

desc "Generate README.md from plugins.json"
task :readme do
  plugins = get_plugins_from_json.select { |plugin| listed? plugin }

  output = <<EOF
# Sketch Plugin Directory

A list of Sketch plugins hosted at GitHub, in alphabetical order.

Plugins that haven’t been updated since before 2020 stay in `plugins.json`, but don’t appear here or on [the website](https://www.sketch.com/plugins/).

**Note:** if you want to add yours, just send a pull request. Please [include an icon](CONTRIBUTING.md#add-an-icon). Once your plugin is added here, it will appear on [the website](https://www.sketch.com/plugins/) as soon as we make a new deploy (that can take anywhere from a few minutes to a few days)

EOF

  plugins.sort_by { |k| [ (k["title"] ? k["title"].downcase : k["name"].downcase), (k["owner"] ? k["owner"].downcase : k["author"].downcase) ] }.each do |plugin|
    output << readme_line(plugin)
  end

  output << "\n\n## Sorted by last update (newest on top)\n\n"

  plugins.sort_by { |k| Time.parse(k["lastUpdated"]) }.reverse.each do |plugin|
    output << readme_line(plugin)
  end

  IO.write('README.md',output)
end

desc "Fix plugin titles"
task :fixtitles do
  json_data = get_plugins_from_json
  json_data.each do |plugin|
    fix_plugin_title plugin
  end
  File.open("plugins-titles-fixed.json","w") do |f|
    f.write(JSON.pretty_generate(json_data, :indent => "  "))
  end
end

desc "Update `lastUpdated` field for all plugins in JSON"
task :lastUpdated do
  require 'octokit'
  abort 'GITHUB_TOKEN is required' if GITHUB_AUTH_TOKEN.to_s.empty?

  client = Octokit::Client.new(:access_token => GITHUB_AUTH_TOKEN)
  json_data = get_plugins_from_json
  metadata = PluginDirectory::GithubMetadata.new(GITHUB_AUTH_TOKEN).fetch(json_data)
  updater = PluginDirectory::RecencyUpdater.new(github_client: client)
  updated = 0

  json_data.each do |plugin|
    next unless plugin['owner'] && plugin['name']

    repository_metadata = metadata["#{plugin['owner']}/#{plugin['name']}"]
    next unless repository_metadata

    updated += 1 if updater.update(plugin, repository_metadata)
  end

  puts "Updated recency for #{updated} plugin(s)"

  save_plugins json_data
end

desc "List authors"
task :authors do
  plugins = get_plugins_from_json
  authors = plugins.map do |plugin|
    author, owner = plugin.values_at('author', 'owner')
    (author && owner ? "#{author} (#{owner})" : author || owner).downcase
  end.uniq.sort
  puts authors
  puts "\n" + authors.size.to_s + " unique authors."
end

desc "Interactive JSON: prompt user for information about their plugin and generate plugins.json and README.md"
task :interactive do
  begin
    save_plugin(prompt_for_plugin)
    puts "plugins.json saved."

    Rake::Task["readme"].invoke
    puts "README.md updated."

    puts "To add your plugin to the plugin directory, open a pull request for https://github.com/sketchplugins/plugin-directory/."
  rescue Interrupt
    exit
  end
end

PLUGIN_BUNDLES_URL = "https://developer.sketch.com/introduction/plugin-bundles/"

def prompt_for_plugin
  if prompt_yes_no("Is your plugin hosted on GitHub?")
    prompt_gh_plugin
  else
    prompt_inputs({ "lastUpdated" => Time.now.utc }, false)
  end
end

def prompt_gh_plugin
  puts "What is the URL of your GitHub project?"
  input = STDIN.gets.strip
  owner, name = input.match(%r{github\.com/([\w-]+)/([\w.-]+)})&.captures

  unless owner && name
    puts "ERROR: '#{input}' is not a valid GitHub repository."
    return prompt_gh_plugin
  end

  name = name.delete_suffix(".git")
  puts "Repository owner: '#{owner}', name: '#{name}'"

  defaults = get_gh_defaults(owner, name)
  branch = defaults.delete("branch")

  prompt_inputs(defaults.merge(get_manifest_defaults(owner, name, branch)), true)
end

def prompt_inputs(defaults, has_github)
  plugin = defaults.dup
  plugin['owner'] = prompt_owner unless has_github

  plugin['title'] = prompt_item("Enter a title for your plugin", defaults["title"], !has_github)
  plugin['description'] = prompt_item("Describe your plugin in 1-2 sentences", defaults["description"], true)
  plugin['homepage'] = prompt_item("Enter the homepage for your plugin", defaults["homepage"], !has_github)
  plugin['author'] = prompt_item("Enter your name", defaults["author"], false)
  plugin['icon'] = prompt_item("Enter the https:// URL of a square PNG, JPEG, or WebP icon", defaults["icon"], false)
  plugin.compact!

  puts "Your plugin:"
  plugin.each { |key, value| puts "\t#{key}: #{value}" }

  return plugin if prompt_yes_no("Is the above information correct?")

  prompt_inputs(plugin, has_github)
end

def prompt_owner
  owner = prompt_item("Enter the person or organisation who owns this plugin (no spaces or special characters)", nil, true)
  return owner if owner.match?(/\A[\w-]+\z/)

  puts "ERROR: Owner can only contain letters, numbers, hyphens, or underscores."
  prompt_owner
end

def prompt_item(prompt, default, required)
  puts "#{prompt} (#{required ? 'required' : 'optional'}): #{default}"
  input = STDIN.gets.strip

  return input unless input.empty?
  return default if default || !required

  puts "ERROR: Required field"
  prompt_item(prompt, default, required)
end

def github_client
  require 'octokit'
  Octokit::Client.new(:access_token => GITHUB_AUTH_TOKEN)
end

def get_gh_defaults(owner, name)
  repo_name = "#{owner}/#{name}"
  puts "Checking for '#{repo_name}' on GitHub..."
  repo = github_client.repo(repo_name)

  {
    "owner" => owner,
    "name" => name,
    "homepage" => repo.homepage.to_s.empty? ? repo.html_url : repo.homepage,
    "description" => repo.description,
    "lastUpdated" => repo.pushed_at,
    "branch" => repo.default_branch
  }
rescue Octokit::NotFound
  puts "ERROR: The repository '#{repo_name}' does not exist or is not publicly accessible on GitHub."
  exit 1
end

def get_manifest_defaults(owner, name, branch)
  content = get_manifest_content(owner, name, branch)
  return {} unless content

  manifest = JSON.parse(content)

  missing = %w[identifier version].select { |key| manifest[key].to_s.empty? }
  unless missing.empty?
    puts "ERROR: The manifest.json file is missing: #{missing.join(', ')}."
    puts "\tWe suggest that you update your plugin's manifest.json file to contain these values before adding it to the plugin-directory."
    puts "\tSee Sketch's requirements for plugin bundles: #{PLUGIN_BUNDLES_URL}"
    prompt_continue
  end

  {
    'title' => manifest['name'],
    'author' => manifest['author'],
    'homepage' => manifest['homepage'],
    'description' => manifest['description']
  }.reject { |_, value| value.to_s.empty? }
rescue JSON::ParserError
  puts "ERROR: The manifest.json file for this plugin is not valid JSON."
  puts "\tWe suggest that you update your plugin to contain a valid manifest.json file before adding it to the plugin-directory."
  puts "\tTry using a JSON validator to check its contents: https://jsonformatter.curiousconcept.com/"
  prompt_continue
  {}
end

def get_manifest_content(owner, name, branch)
  repo_name = "#{owner}/#{name}"
  client = github_client

  puts "Checking for manifest.json file in '#{repo_name}' on GitHub..."
  manifest = client.tree(repo_name, branch, :recursive => true).tree.find do |item|
    item.path.downcase.end_with?(".sketchplugin/contents/sketch/manifest.json")
  end

  if manifest
    blob = client.blob(repo_name, manifest.sha)
    content = blob.encoding == "base64" ? blob.content.unpack1("m") : blob.content
    return content.force_encoding("utf-8")
  end

  puts "ERROR: The plugin in the repository '#{repo_name}' does not have a manifest.json file."
  puts "\tWe suggest that you update your plugin to contain a valid manifest.json file before adding it to the plugin-directory."
  puts "\tSee Sketch's requirements for plugin bundles: #{PLUGIN_BUNDLES_URL}"
  prompt_continue
  nil
end

def prompt_continue
  exit unless prompt_yes_no("Are you sure you want to continue?")
end

def prompt_yes_no(prompt)
  puts "#{prompt} (y/n)"
  input = STDIN.gets.strip.downcase
  return true if input.start_with?('y')
  return false if input.start_with?('n')

  puts "ERROR: Respond with 'y' or 'n'."
  prompt_yes_no(prompt)
end

def save_plugin(plugin)
  plugins = get_plugins_from_json
  existing = find_duplicate(plugin, plugins)

  if existing
    puts "ERROR: Found another plugin with the same owner & title."
    exit unless prompt_yes_no("Would you like to update the existing plugin instead?")
    existing.merge!(plugin)
  else
    plugins << plugin
  end

  save_plugins plugins
end

def find_duplicate(plugin, plugins)
  key = ->(entry) { [entry["name"] || entry["title"], entry["owner"] || entry["author"]].map { |part| part.to_s.downcase } }
  plugins.find { |saved_plugin| key.call(saved_plugin) == key.call(plugin) }
end

desc "Print Star Ranking"
task :stars do
  require 'octokit'
  client = Octokit::Client.new(:access_token => GITHUB_AUTH_TOKEN)

  github_plugins.each do |plugin|
    plugin_url = plugin['owner'] + "/" + plugin['name']
    begin
      repo = client.repo(plugin_url)
      puts "#{repo.watchers},#{titlefy(plugin['name'])}"
    rescue StandardError
      puts "— Repo not available for #{plugin_url}"
    end
  end
end

desc "Default: generate README.md from plugin"
task :default => :readme
