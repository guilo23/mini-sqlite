describe 'database' do
  before { File.delete("db_teste.db") if File.exist?("db_teste.db") }
  after { File.delete("db_teste.db") if File.exist?("db_teste.db") }

  def run_script(commands)
    raw_output = nil
    IO.popen("./db db_teste.db", "r+") do |pipe|
      begin
        commands.each do |command|
          pipe.puts command
        end
      rescue Errno::EPIPE
        # The program ended before reading everything.
      end

      pipe.close_write

      # Read entire output
      raw_output = pipe.gets(nil)
    end
    raw_output.split("\n")
  end

  it 'inserts and retrieves a row' do
    result = run_script([
      "insert 1 user1 person1@example.com",
      "select",
      ".exit",
    ])
    expect(result).to eq([
      "db > Executed.",
      "db > (1, user1, person1@example.com)",
      "Executed.",
      "db > ",
    ])
  end

  it 'keeps rows in order across several pages' do
    ids = (1..200).to_a
    result = run_script(ids.reverse.map { |i| "insert #{i} user#{i} person#{i}@example.com" } + ["select", ".exit"])
    rows = result.grep(/\(\d+, /).map { |line| line[/\((\d+),/, 1].to_i }
    expect(rows).to eq(ids)
  end

  it 'stops when the file reaches the page limit' do
    result = run_script((1..1401).map { |i| "insert #{i} user#{i} person#{i}@example.com" } + [".exit"])
    expect(result.last).to include("out of bounds")
  end

  it 'rejects an insert with missing fields' do
    result = run_script(["insert 1", "select", ".exit"])
    expect(result).to eq([
      "db > Syntax error. Use: insert <id> <username> <email>",
      "db > Executed.",
      "db > ",
    ])
  end

  it 'allows inserting strings that are the maximum length' do
    long_username = "a"*32
    long_email = "a"*255
    script = [
      "insert 1 #{long_username} #{long_email}",
      "select",
      ".exit",
    ]
    result = run_script(script)
    expect(result).to eq([
      "db > Executed.",
      "db > (1, #{long_username}, #{long_email})",
      "Executed.",
      "db > ",
    ])
  end
  it 'prints error message if strings are too long' do
      long_username = "a"*33
      long_email = "a"*256
      script = [
        "insert 1 #{long_username} #{long_email}",
        "select",
        ".exit",
      ]
      result = run_script(script)
      expect(result).to eq([
        "db > String is to Long",
        "db > Executed.",
        "db > ",
      ])
  end
  it 'prints an error message if id is negative' do
    script = [
      "insert -1 cstack foo@bar.com",
      "select",
      ".exit",
    ]
    result = run_script(script)
    expect(result).to eq([
      "db > id must be positive",
      "db > Executed.",
      "db > ",
    ])
  end
it 'keeps data after closing connection' do
  result1 = run_script([
    "insert 1 user1 person1@example.com",
    ".exit",
  ])
  expect(result1).to eq([
    "db > Executed.",
    "db > ",
  ])
  result2 = run_script([
    "select",
    ".exit",
  ])
  expect(result2).to eq([
    "db > (1, user1, person1@example.com)",
    "Executed.",
    "db > ",
  ])
end
  it 'prints constants' do
    script =[".constants",
             ".exit",
    ]
    result = run_script(script)

    expect(result).to eq([
      "db > constants",
      "ROW_SIZE: 293",
      "COMMON_NODE_HEADER_SIZE: 6",
       "LEAF_NODE_HEADER_SIZE: 14",
      "LEAF_NODE_CELL_SIZE: 297",
      "LEAF_NODE_SPACE_FOR_CELLS: 4082",
      "LEAF_NODE_MAX_CELLS: 13",
      "db > ",
    ])
  end
    it 'allows printing out the structure of a one-node btree' do
    script = [3, 1, 2].map do |i|
      "insert #{i} user#{i} person#{i}@example.com"
    end
    script << ".btree"
    script << ".exit"
    result = run_script(script)

    expect(result).to eq([
      "db > Executed.",
      "db > Executed.",
      "db > Executed.",
      "db > Tree:",
      "- leaf (size 3)",
      " -1",
      " -2",
      " -3",
      "db > "
    ])
  end
    it 'prints an error message if there is a duplicate id' do
    script = [
      "insert 1 user1 person1@example.com",
      "insert 1 user1 person1@example.com",
      "select",
      ".exit",
    ]
    result = run_script(script)
    expect(result).to eq([
      "db > Executed.",
      "db > Error: Duplicate key.",
      "db > (1, user1, person1@example.com)",
      "Executed.",
      "db > ",
    ])
  end
  it 'splits a full leaf into two' do
    script = (1..14).map { |i| "insert #{i} user#{i} person#{i}@example.com" }
    result = run_script(script + [".btree", ".exit"])
    expect(result[14..]).to eq(
      ["db > Tree:", "- internal (size 1)", " - leaf (size 7)"] +
      (1..7).map { |i| "  -#{i}" } +
      [" - key 7", " - leaf (size 7)"] +
      (8..14).map { |i| "  -#{i}" } +
      ["db > "]
    )
  end
end
