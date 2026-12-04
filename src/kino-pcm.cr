require "./g711"

module Kino::PCM
  class Error < Exception
  end

  # Decodes one byte-aligned PCM or G.711 sample, independently of a container.
  def self.decode_sample(data : Bytes, offset : Int32, bytes_per_sample : Int32, *,
                         big_endian : Bool = false, float : Bool = false,
                         unsigned : Bool = false, companding : String? = nil) : Float32
    unless offset >= 0 && bytes_per_sample.in?(1..8) && offset.to_i64 + bytes_per_sample <= data.size
      raise Error.new("Invalid PCM sample bounds")
    end
    case companding
    when "ulaw" then return G711.decode_ulaw(data[offset])
    when "alaw" then return G711.decode_alaw(data[offset])
    when nil
    else raise Error.new("Unsupported PCM companding")
    end
    return (data[offset].to_i32 - 128) / 128.0_f32 if unsigned && bytes_per_sample == 1
    return decode_float(data, offset, bytes_per_sample, big_endian) if float
    raise Error.new("Unsupported integer PCM width") unless bytes_per_sample.in?(1..4)
    value = 0_i64
    bytes_per_sample.times do |index|
      byte = data[offset + (big_endian ? index : bytes_per_sample - index - 1)]
      value = (value << 8) | byte
    end
    bits = bytes_per_sample * 8
    value = (value << (64 - bits)) >> (64 - bits)
    (value.to_f64 / (1_i64 << (bits - 1))).to_f32
  end

  private def self.decode_float(data : Bytes, offset : Int32, width : Int32, big_endian : Bool) : Float32
    format = big_endian ? IO::ByteFormat::BigEndian : IO::ByteFormat::LittleEndian
    case width
    when 4 then format.decode(Float32, data[offset, 4]).clamp(-1.0_f32, 1.0_f32)
    when 8 then format.decode(Float64, data[offset, 8]).to_f32.clamp(-1.0_f32, 1.0_f32)
    else        raise Error.new("PCM float samples must be 4 or 8 bytes")
    end
  end
end
