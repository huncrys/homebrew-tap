class Glab < Formula
  desc "Open-source GitLab command-line tool"
  homepage "https://gitlab.com/gitlab-org/cli"
  url "https://gitlab.com/gitlab-org/cli.git",
    tag:      "v1.141.0",
    revision: "891223a45848a277aa6baec87b1dfaa1a336a5c3"
  license "MIT"
  head "https://gitlab.com/gitlab-org/cli.git", branch: "main"

  bottle do
    root_url "https://ghcr.io/v2/huncrys/tap"
    rebuild 1
    manifest_sha256 "a1f9dd976936cbb90f4b27d5cd441da4e039c566a816094d3e8a7d77b088df1b"
    sha256 cellar: :any_skip_relocation, arm64_golden_gate: "00740c768792b8ee6928bcc061f988d3e847a3c28bcea5361060f4f0a1843dfb"
    sha256 cellar: :any_skip_relocation, arm64_linux:       "1567e89b1dda4e39ed8082b0fa17be4e4444d1d21fb0e5ec2ab3f6112c34c4cc"
    sha256 cellar: :any_skip_relocation, x86_64_linux:      "775ba22e07fdd7d936f65a892b0144bd50f117716277d4a5e3b4ad79ace8550b"
  end

  depends_on "go" => :build

  # https://oaklab.hu/oaklab/glab-patches
  resource "patches" do
    url "https://oaklab.hu/oaklab/glab-patches.git",
        revision: "bc05d775e33d9e8839197d73a5e485a9fe067c1b"
  end

  def install
    resource("patches").stage do
      patchdir = Dir.pwd
      Dir.chdir(buildpath) do
        Dir["#{patchdir}/*.patch"].each { |patch| system "patch", "-p1", "-i", patch }
      end
    end

    ENV["CGO_ENABLED"] = "1" if OS.mac?
    system "make"
    bin.install "bin/glab"
    generate_completions_from_executable(bin/"glab", "completion", "--shell")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/glab --version")

    # no-telemetry.patch: the telemetry hook setup must be compiled out
    # entirely, not merely disabled at runtime.
    refute_match "setupTelemetryHook", shell_output("strings #{bin}/glab")

    # A `host` set in config.yml must not hide a repo's real remote when it
    # points at a different, self-hosted GitLab instance; only an explicit
    # override (e.g. GITLAB_HOST) should. Fixed upstream in 1.125.0 (was
    # fix-host-override-hides-remotes.patch); kept as a regression check.
    # Using gitlab.com as the configured default would not exercise the bug,
    # since it is also glinstance's hardcoded default -- use a third host.
    (testpath/"repo").mkpath
    cd testpath/"repo" do
      system "git", "init", "-q"
      system "git", "remote", "add", "origin", "https://gitlab.selfhosted.invalid/foo/bar.git"
    end

    host_config = testpath/"host-config"
    host_config.mkpath
    (host_config/"config.yml").write "host: gitlab.otherdefault.invalid\n"
    (host_config/"config.yml").chmod 0600
    ENV["GLAB_CONFIG_DIR"] = host_config

    output = cd(testpath/"repo") { shell_output("#{bin}/glab issue list 2>&1", 1) }
    assert_match "Configured remotes: gitlab.selfhosted.invalid", output
    refute_match "gitlab.otherdefault.invalid", output
  end
end
