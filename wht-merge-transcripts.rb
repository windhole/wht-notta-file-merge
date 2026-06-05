#!/usr/bin/env ruby
# frozen_string_literal: true

require 'time'

# 発言を保持する構造体
Utterance = Struct.new(:speaker, :time_str, :seconds, :content)

def parse_file(file_path)
  unless File.exist?(file_path)
    warn "Warning: File not found - #{file_path}"
    return []
  end

  utterances = []
  current_speaker = nil
  current_time_str = nil
  current_seconds = nil
  current_content = []

  # ファイル名からデフォルトの話者名を推測（例: 05_amano.txt -> amano）
  default_speaker = File.basename(file_path, '.*').sub(/^\d+_/, '')

  File.foreach(file_path) do |line|
    line = line.strip
    next if line.empty?

    # などのメタデータ記述を除去
    line = line.sub(/^\\s*/, '')

    # 発言開始パターンのマッチング（例: "天野さん 06:14", "大嶋さん 01:02:10"）
    # タイムスタンプが「分:秒」または「時:分:秒」の双方に対応
    if line =~ /^(.+?)\s+(\d{1,2}:\d{2}(?::\d{2})?)$/
      # 新しい発言が始まったら、前の発言を保存
      if current_speaker && !current_content.empty?
        utterances << Utterance.new(current_speaker, current_time_str, current_seconds, current_content.join("\n"))
      end

      current_speaker = $1
      current_time_str = $2
      current_seconds = time_str_to_seconds(current_time_str)
      current_content = []
    elsif current_speaker
      # 発言本文（複数行に渡る場合を考慮）
      current_content << line
    else
      # 最初のタイムスタンプが出る前の行の扱い
      current_speaker = default_speaker
      current_time_str = "00:00"
      current_seconds = 0
      current_content << line
    end
  end

  # 最後の発言を保存
  if current_speaker && !current_content.empty?
    utterances << Utterance.new(current_speaker, current_time_str, current_seconds, current_content.join("\n"))
  end

  utterances
end

# タイムスタンプ文字列を比較用の秒数に変換するヘルパー
def time_str_to_seconds(time_str)
  parts = time_str.split(':').map(&:to_i)
  case parts.size
  when 2 # 分:秒
    parts[0] * 60 + parts[1]
  when 3 # 時:分:秒
    parts[0] * 3600 + parts[1] * 60 + parts[2]
  else
    0
  end
end

# メイン処理
def main
  if ARGV.empty?
    puts "Usage: ruby merge_transcripts.rb <file1.txt> <file2.txt> [file3.txt ...]"
    exit 1
  end

  all_utterances = []

  # すべての入力ファイルをパースして1つの配列に集約
  ARGV.each do |file_path|
    all_utterances.concat(parse_file(file_path))
  end

  # タイムスタンプ（秒数）で昇順ソート
  # 同じ秒数の場合は話者名でソートして順序を安定させる
  sorted_utterances = all_utterances.sort_by { |u| [u.seconds, u.speaker] }

  # 標準出力へ整形して出力
  sorted_utterances.each do |u|
    puts "#{u.speaker} #{u.time_str}"
    puts u.content
    puts "" # 発言ごとの改行
  end
end

main if __FILE__ == $PROGRAM_NAME
