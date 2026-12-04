require "spec"
require "../src/kino-pcm"

describe Kino::PCM do
  it "decodes signed and unsigned samples independently" do
    Kino::PCM.decode_sample(Bytes[0, 128], 0, 2).should eq(-1.0_f32)
    Kino::PCM.decode_sample(Bytes[255, 255, 127], 0, 3).should eq(8388607.0_f32 / 8388608)
    Kino::PCM.decode_sample(Bytes[0], 0, 1, unsigned: true).should eq(-1.0_f32)
  end

  it "decodes G711 silence without AIFF" do
    Kino::PCM::G711.decode_ulaw(255_u8).should eq(0.0_f32)
    Kino::PCM::G711.decode_alaw(0xD5_u8).should eq(8.0_f32 / 32768)
  end
end

describe "PCM formats" do
  it "decodes big-endian integer and floating point samples" do
    Kino::PCM.decode_sample(Bytes[128, 0], 0, 2, big_endian: true).should eq(-1.0_f32)
    Kino::PCM.decode_sample(Bytes[128, 0, 0], 0, 3, big_endian: true).should eq(-1.0_f32)
    Kino::PCM.decode_sample(Bytes[0, 0, 0, 128], 0, 4).should eq(-1.0_f32)
    io = IO::Memory.new
    io.write_bytes(0.25_f64, IO::ByteFormat::BigEndian)
    Kino::PCM.decode_sample(io.to_slice, 0, 8, float: true, big_endian: true).should eq(0.25_f32)
  end

  it "rejects truncated samples and unsupported widths" do
    expect_raises(Kino::PCM::Error) { Kino::PCM.decode_sample(Bytes[0], 0, 2) }
    expect_raises(Kino::PCM::Error) { Kino::PCM.decode_sample(Bytes.new(8), 0, 5) }
    expect_raises(Kino::PCM::Error) { Kino::PCM.decode_sample(Bytes.new(8), 0, 2, float: true) }
  end
end
