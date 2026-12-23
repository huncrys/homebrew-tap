class Chglog < Formula
  desc "Changelog management library and tool"
  homepage "https://github.com/goreleaser/chglog"
  url "https://github.com/goreleaser/chglog/archive/refs/tags/v0.7.6.tar.gz"
  sha256 "b24213d168803977a0fdec0600385dfba6131c447b1df93da437101eb024c7b1"
  license "MIT"
  head "https://github.com/goreleaser/chglog.git", branch: "main"

  bottle do
    root_url "https://ghcr.io/v2/huncrys/tap"
    rebuild 1
    manifest_sha256 "df960ffee57fd1ab5a6e1ee0667b4cdd16c43337749fa152ce2791238f7968f8"
    sha256 cellar: :any_skip_relocation, arm64_golden_gate: "51342d468c648a310112d4e24e6abc90c9f5d3745b3d6a2b9a831d0d149c4932"
    sha256 cellar: :any_skip_relocation, arm64_linux:       "de0e55add51abf54ed20c4f68976bb2373b3c23f1f2169faec714b6c4a954444"
    sha256 cellar: :any,                 x86_64_linux:      "179ff11c556aa34c9c0accfd046296270cc1b6c1fea1ae26f80f9d9de2b9dbdb"
  end

  depends_on "homebrew/core/go" => :build

  def install
    system "go", "build", *std_go_args(ldflags: "-s -w -X main.version=v#{version}"), "./cmd/chglog"

    pkgshare.install "testdata/gold-init-changelog.yml", "testdata/TestFormatChangelog-deb"

    generate_completions_from_executable(bin/"chglog", shell_parameter_format: :cobra)
  end

  test do
    system bin/"chglog", "format",
      "-i", pkgshare/"gold-init-changelog.yml",
      "-o", testpath/"TestFormatChangelog-deb",
      "-t", "deb",
      "-p", "TestFormatChangelog-deb"
    assert_equal (pkgshare/"TestFormatChangelog-deb").read, (testpath/"TestFormatChangelog-deb").read
  end
end
