RSpec.describe TurboTests::CLI do
  subject(:output) { `bundle exec turbo_tests -f d #{fixture} --seed 1234`.strip }

  before { output }

  context "errors outside of examples" do
    let(:expected_start_of_output) {
      %(
1 processes for 1 specs, ~ 1 specs per process

Randomized with seed 1234


An error occurred while loading #{fixture}.
\e[31mFailure/Error: \e[0m\e[1;34m1\e[0m / \e[1;34m0\e[0m\e[0m
\e[31m\e[0m
\e[31mZeroDivisionError:\e[0m
\e[31m  divided by 0\e[0m
\e[36m# #{fixture}:4:in `/'\e[0m
\e[36m# #{fixture}:4:in `block in <top (required)>'\e[0m
\e[36m# #{fixture}:1:in `<top (required)>'\e[0m
).strip
    }
    let(:expected_end_of_output) do
      "0 examples, 0 failures\n"\
        "\n\n"\
        "Randomized with seed 1234"
    end

    let(:fixture) { "./fixtures/rspec/errors_outside_of_examples_spec.rb" }

    it "reports" do
      expect($?.exitstatus).to eql(1)

      expect(output).to start_with(expected_start_of_output)
      expect(output).to end_with(expected_end_of_output)
    end
  end

  context "pending exceptions", :aggregate_failures do
    let(:fixture) { "./fixtures/rspec/pending_exceptions_spec.rb" }

    it "reports" do
      expect($?.exitstatus).to eql(0)

      [
        "is implemented but skipped with 'pending' (PENDING: TODO: skipped with 'pending')",
        "is implemented but skipped with 'skip' (PENDING: TODO: skipped with 'skip')",
        "is implemented but skipped with 'xit' (PENDING: Temporarily skipped with xit)",

        "Pending: (Failures listed here are expected and do not affect your suite's status)",

        %{
Fixture of spec file with pending failed examples is implemented but skipped with 'pending'
     # TODO: skipped with 'pending'
     Failure/Error: DEFAULT_FAILURE_NOTIFIER = lambda { |failure, _opts| raise failure }

       expected: 3
            got: 2

       (compared using ==)
        }.strip,

        %(
Fixture of spec file with pending failed examples is implemented but skipped with 'skip'
     # TODO: skipped with 'skip'
        ).strip,

        %(
Fixture of spec file with pending failed examples is implemented but skipped with 'xit'
     # Temporarily skipped with xit
        ).strip
      ].each do |part|
        expect(output).to include(part)
      end

      expect(output).to end_with("3 examples, 0 failures, 3 pending\n\n\nRandomized with seed 1234")
    end
  end

  describe "--only-group" do
    # By file size, pending_exceptions_spec.rb is in group 1 and failing_spec.rb in group 2.
    subject(:output) do
      `bundle exec turbo_tests -f d -n 2 ./fixtures/rspec/failing_spec.rb ./fixtures/rspec/pending_exceptions_spec.rb -- --only-group #{group}`.strip
    end

    context "with group 1" do
      let(:group) { 1 }

      it "runs only that group's files and exits", :aggregate_failures do
        expect($?.exitstatus).to eql(0)
        expect(output).to start_with("1 processes for 1 specs")
        expect(output).to include("3 examples, 0 failures, 3 pending")
        expect(output).not_to include("Failing example group")
      end
    end

    context "with groups 1 and 2" do
      let(:group) { "1,2" }

      it "runs both groups" do
        expect(output).to start_with("2 processes for 2 specs")
        expect(output).to include("4 examples, 1 failure, 3 pending")
      end
    end
  end

  describe "extra_failure_lines" do
    let(:fixture) { "./fixtures/rspec/failing_spec.rb" }

    it "outputs extra_failure_lines" do
      expect($?.exitstatus).to eql(1)

      expect(output).to include("Test info in extra_failure_lines")
    end
  end
end
