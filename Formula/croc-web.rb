class CrocWeb < Formula
  desc "Browser front end and relay bridge for croc file transfers"
  homepage "https://github.com/schollz/croc"
  url "https://github.com/schollz/croc/archive/refs/tags/v11.7.4.tar.gz"
  sha256 "e27a943811ced886d652a52682f41816cc02d13a2b6c9fe7eb94fdb2f9f1e440"
  license "MIT"
  head "https://github.com/schollz/croc.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on "go" => :build
  depends_on "node" => :build

  def install
    # The web client is built with npm and embedded into the Go binary.
    # Install scripts stay on: the @schollz/pqpake git dependency builds itself in its prepare script.
    system "npm", "ci", "--prefix", "web", *(std_npm_args(prefix: false) - ["--ignore-scripts"])
    system "npm", "run", "embed", "--prefix", "web"

    ENV["CGO_ENABLED"] = "0"
    system "go", "build", *std_go_args(ldflags: "-s -w"), "./cmd/croc-web"
  end

  service do
    run [opt_bin/"croc-web", "--bind", "127.0.0.1:9014"]
    keep_alive true
    log_path var/"log/croc-web.log"
    error_log_path var/"log/croc-web.log"
  end

  test do
    assert_match "croc-web version #{version}", shell_output("#{bin}/croc-web --version")

    port = free_port
    pid = spawn bin/"croc-web", "--bind", "127.0.0.1:#{port}", "--relays", "127.0.0.1"
    begin
      sleep 3
      # Browsers get the embedded web client; curl without a browser user agent gets the install script.
      assert_match "<html", shell_output("curl -fsS -A Mozilla/5.0 http://127.0.0.1:#{port}/")
    ensure
      Process.kill("TERM", pid)
      Process.wait(pid)
    end
  end
end
