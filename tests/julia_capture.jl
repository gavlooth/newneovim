# julia --startup-file=no ~/.config/nvim/tests/julia_capture.jl
using Test, Logging
include(expanduser("~/.julia/repl_capture.jl"))

@testset "Julia editor output capture" begin
    original_stdout, original_stderr = stdout, stderr
    original_logger = current_logger()
    redirect_stdout(devnull) do
        value = capture_eval() do
            println("hello stdout")
            println(stderr, "hello stderr")
            @info "hello log" count=3
            42
        end
        @test value == 42
        @test occursin("hello stdout", captured_output[])
        @test occursin("hello stderr", captured_output[])
        @test occursin("hello log", captured_output[])
        @test occursin("count = 3", captured_output[])

        @test_throws ErrorException capture_eval() do
            println("before error")
            error("expected failure")
        end
        @test captured_output[] == "before error\n"
        @test stderr === original_stderr
        @test current_logger() === original_logger

        # More than a pipe buffer: the reader must drain concurrently.
        capture_eval() do
            print(repeat("λ", 100_000))
        end
        @test captured_output[] == repeat("λ", 100_000)

        capture_eval(() -> nothing)
        @test isempty(captured_output[])

        # A task outliving the evaluation must not log into a closed pipe.
        late_log = IOBuffer()
        with_logger(ConsoleLogger(late_log)) do
            task = capture_eval() do
                @async begin
                    sleep(0.1)
                    @info "late background log"
                end
            end
            wait(task)
            @test !istaskfailed(task)
            @test occursin("late background log", String(take!(late_log)))
            @test isempty(captured_output[])
        end

        with_logger(NullLogger()) do
            capture_eval() do
                @info "disabled log"
            end
            @test isempty(captured_output[])
        end
    end
    @test stdout === original_stdout
    @test stderr === original_stderr
    @test current_logger() === original_logger
end
