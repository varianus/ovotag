unit testmp3_v24;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, zstream, fpcunit, testutils, testregistry, testdecorator, testreader, basetag, file_mp3, tag_id3v2, CommonFunctions;

type

  { TMP3TestSetup }

  TMp3TestSetupv24 = class(TReaderTestSetup)
  protected
    function GetFileName: string; override;
    function GetClass: TTagReaderClass; override;
  end;

  { TMp3Testv24 }

  TMp3Testv24 = class(TReaderTest)
  protected
    function CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean; override;
  published
    procedure TestExtraComment;
    procedure TestBitRate;
    procedure TestChannelMode;
    procedure TestSampling;
    procedure TestClearedFramesAndSizeSync;
    procedure TestCompressedAndUnsyncFrames;
    procedure TestEmbeddedNulExtraction;
  end;


implementation

{ TMP3TestSetup }

function TMp3TestSetupv24.GetFileName: string;
begin
  Result := TEST_PATH + 'sample-mp3-v2.4.mp3';
end;

function TMp3TestSetupv24.GetClass: TTagReaderClass;
begin
  Result := TMP3Reader;
end;

{ TMp3Testv24 }

function TMp3Testv24.CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean;
begin
  UnusedKey := 'TPUB';
  UnusedVal := 'OvoTag Unused Publisher v24';
  ATags.SetFrameValue(UnusedKey, UnusedVal, TID3Frame);
  Result := True;
end;

procedure TMp3Testv24.TestExtraComment;
var
  i: integer;
  Comment: string;
  CommentNo:integer;
begin
  CommentNo:=0;
  for i := 0 to Tags.Tags.Count - 1 do
    if Tags.Tags.Frames[i] is TID3FrameComment then
      with Tags.Tags.Frames[i] as TID3FrameComment do
        begin
          Comment := AsString;
          if LanguageID = 'ita' then
             begin
               AssertEquals('ID3v1 Comment', Description);
               AssertEquals('à Commento ò', Comment);
               inc(CommentNo);
             end;
          if LanguageID = 'xxx' then
             begin
               AssertEquals(Description,'');
               AssertEquals('à Commento ò', Comment);
               inc(CommentNo);
             end;
          if LanguageID = 'eng' then
             begin
               AssertEquals('ç Description ç', Description);
               AssertEquals('@ Real Comment ì', Comment);
               inc(CommentNo);
             end;

        end;
  AssertEquals(3, CommentNo);
end;

procedure TMp3Testv24.TestBitRate;
begin
  AssertEquals(64, Tags.MediaProperty.BitRate);
end;

procedure TMp3Testv24.TestSampling;
begin
  AssertEquals(44100, Tags.MediaProperty.Sampling);
end;

procedure TMp3Testv24.TestChannelMode;
begin
  AssertEquals('Stereo', Tags.MediaProperty.ChannelMode);
end;

procedure TMp3Testv24.TestClearedFramesAndSizeSync;
var
  WorkCopy, StrayTmp, BackupFile: string;
  Src, Dst: TFileStream;
  Writer, Reloaded: TMP3Reader;
  Edited, ReadBack: TCommonTags;
  Header: TID3Header;
  AudioSync: array[0..1] of byte;
  TagEndPos: int64;
begin
  WorkCopy := GetTempFileName('', 'ovotag_mp3clr_') + '.mp3';
  StrayTmp := ChangeFileExt(WorkCopy, '.~..mp3');
  BackupFile := WorkCopy + '.~bak';
  Writer := nil;
  Reloaded := nil;
  try
    Src := TFileStream.Create(TEST_PATH + 'sample-mp3-v2.4.mp3', fmOpenRead or fmShareDenyNone);
    try
      Dst := TFileStream.Create(WorkCopy, fmCreate or fmOpenReadWrite or fmShareDenyNone);
      try
        Dst.CopyFrom(Src, Src.Size);
      finally
        Dst.Free;
      end;
    finally
      Src.Free;
    end;

    Writer := TMP3Reader.Create(WorkCopy);
    Edited := Writer.GetCommonTags;
    Edited.Title := StringOfChar('X', 2500); // exceed any existing padding to force full rebuild
    Edited.Album := '';
    Edited.AlbumArtist := '';
    Edited.Comment := '';
    Writer.SetCommonTags(Edited);
    AssertTrue(Writer.SaveToFile(WorkCopy));
    FreeAndNil(Writer);

    Src := TFileStream.Create(WorkCopy, fmOpenRead or fmShareDenyNone);
    try
      Src.ReadBuffer(Header, SizeOf(Header));
      AssertEquals(ID3_HEADER_MARKER, Header.Marker);
      TagEndPos := SizeOf(Header) + SyncSafe_Decode(Header.size);
      Src.Seek(TagEndPos, soFromBeginning);
      Src.ReadBuffer(AudioSync[0], 2);
      // Must land cleanly on the MPEG sync word ($FF $Ex/$Fx), not 10 bytes per cleared frame into it
      AssertEquals($FF, AudioSync[0]);
      AssertTrue((AudioSync[1] and $E0) = $E0);
    finally
      Src.Free;
    end;

    Reloaded := TMP3Reader.Create(WorkCopy);
    ReadBack := Reloaded.GetCommonTags;
    AssertEquals(StringOfChar('X', 2500), ReadBack.Title);
    AssertEquals(44100, Reloaded.MediaProperty.Sampling);
    AssertEquals(64, Reloaded.MediaProperty.BitRate);
    AssertEquals(4, trunc(Reloaded.Duration / 1000));
  finally
    Reloaded.Free;
    Writer.Free;
    if FileExists(WorkCopy) then DeleteFile(WorkCopy);
    if FileExists(StrayTmp) then DeleteFile(StrayTmp);
    if FileExists(BackupFile) then DeleteFile(BackupFile);
  end;
end;

procedure TMp3Testv24.TestCompressedAndUnsyncFrames;
  procedure WriteBE32(S: TStream; V: DWord);
  var
    BE: DWord;
  begin
    BE := NtoBE(V);
    S.WriteBuffer(BE, 4);
  end;

  procedure WriteBE16(S: TStream; V: Word);
  var
    BE: Word;
  begin
    BE := NtoBE(V);
    S.WriteBuffer(BE, 2);
  end;

var
  RawPayload, CompPayload, TagStream: TMemoryStream;
  Comp: TCompressionStream;
  Parsed: TID3Tags;
  Hdr: TID3Header;
  DummyBmp, DummyPng, ReadBackBytes: rawbytestring;
  DLI, TagLen: DWord;
  FID: array[0..3] of AnsiChar;
begin
  // 1. Test ID3v2.4 compressed APIC (flags = $0009: compression + data length indicator)
  DummyBmp := 'BM' + StringOfChar(#$41, 128);
  RawPayload := TMemoryStream.Create;
  CompPayload := TMemoryStream.Create;
  TagStream := TMemoryStream.Create;
  Parsed := TID3Tags.Create;
  try
    RawPayload.WriteByte(0); // ISO-8859-1
    RawPayload.WriteBuffer(PAnsiChar('image/bmp' + #0)^, 10);
    RawPayload.WriteByte(3); // Front cover
    RawPayload.WriteByte(0); // Empty description
    RawPayload.WriteBuffer(DummyBmp[1], Length(DummyBmp));

    Comp := TCompressionStream.Create(clDefault, CompPayload, False);
    try
      Comp.WriteBuffer(RawPayload.Memory^, RawPayload.Size);
    finally
      Comp.Free;
    end;

    Hdr.Marker := ID3_HEADER_MARKER;
    Hdr.Version := 4;
    Hdr.Flags := 0;
    TagLen := (10 + 4 + CompPayload.Size) + (10 + 7);
    Hdr.size := SyncSafe_Encode(TagLen);
    TagStream.WriteBuffer(Hdr, SizeOf(Hdr));

    FID := 'APIC';
    TagStream.WriteBuffer(FID, 4);
    DLI := SyncSafe_Encode(4 + CompPayload.Size);
    TagStream.WriteBuffer(DLI, 4);
    WriteBE16(TagStream, $0009); // Compression ($0008) + Data Length Indicator ($0001)
    DLI := SyncSafe_Encode(RawPayload.Size);
    TagStream.WriteBuffer(DLI, 4);
    TagStream.WriteBuffer(CompPayload.Memory^, CompPayload.Size);

    // 2. Also test ID3v2.4 frame-level unsync ($0002): UTF-16LE 'ÿ' (#$00FF -> $FF $00 unsynced as $FF $00 $00)
    FID := 'TIT2';
    TagStream.WriteBuffer(FID, 4);
    DLI := SyncSafe_Encode(7);
    TagStream.WriteBuffer(DLI, 4);
    WriteBE16(TagStream, $0002);
    TagStream.WriteByte($01); // UTF-16 BOM
    TagStream.WriteByte($FF);
    TagStream.WriteByte($00); // inserted unsync zero after BOM $FF
    TagStream.WriteByte($FE);
    TagStream.WriteByte($FF); // low byte of U+00FF
    TagStream.WriteByte($00); // inserted unsync zero
    TagStream.WriteByte($00); // high byte of U+00FF

    TagStream.Position := 0;
    AssertTrue(Parsed.ReadFromStream(TagStream));
    AssertEquals(1, Parsed.ImageCount);
    AssertEquals('image/bmp', Parsed.Images[0].MIMEType);
    AssertEquals(Length(DummyBmp), Parsed.Images[0].Image.Size);
    SetLength(ReadBackBytes, Parsed.Images[0].Image.Size);
    Parsed.Images[0].Image.Position := 0;
    Parsed.Images[0].Image.ReadBuffer(ReadBackBytes[1], Length(ReadBackBytes));
    AssertEquals(DummyBmp, ReadBackBytes);
    AssertEquals('ÿ', Parsed.GetCommonTags.Title);
  finally
    Parsed.Free;
    TagStream.Free;
    CompPayload.Free;
    RawPayload.Free;
  end;

  // 3. Test ID3v2.3 compressed APIC (flags = $0080: compression + 4-byte BE uncompressed size)
  DummyPng := #137'PNG'#13#10#26#10 + StringOfChar(#$55, 96);
  RawPayload := TMemoryStream.Create;
  CompPayload := TMemoryStream.Create;
  TagStream := TMemoryStream.Create;
  Parsed := TID3Tags.Create;
  try
    RawPayload.WriteByte(0);
    RawPayload.WriteBuffer(PAnsiChar('image/png' + #0)^, 10);
    RawPayload.WriteByte(3);
    RawPayload.WriteByte(0);
    RawPayload.WriteBuffer(DummyPng[1], Length(DummyPng));

    Comp := TCompressionStream.Create(clDefault, CompPayload, False);
    try
      Comp.WriteBuffer(RawPayload.Memory^, RawPayload.Size);
    finally
      Comp.Free;
    end;

    Hdr.Marker := ID3_HEADER_MARKER;
    Hdr.Version := 3;
    Hdr.Flags := 0;
    Hdr.size := SyncSafe_Encode(10 + 4 + CompPayload.Size);
    TagStream.WriteBuffer(Hdr, SizeOf(Hdr));

    FID := 'APIC';
    TagStream.WriteBuffer(FID, 4);
    WriteBE32(TagStream, 4 + CompPayload.Size);
    WriteBE16(TagStream, $0080); // ID3v2.3 compression flag
    WriteBE32(TagStream, RawPayload.Size);
    TagStream.WriteBuffer(CompPayload.Memory^, CompPayload.Size);

    TagStream.Position := 0;
    AssertTrue(Parsed.ReadFromStream(TagStream));
    AssertEquals(1, Parsed.ImageCount);
    AssertEquals('image/png', Parsed.Images[0].MIMEType);
    AssertEquals(Length(DummyPng), Parsed.Images[0].Image.Size);
    SetLength(ReadBackBytes, Parsed.Images[0].Image.Size);
    Parsed.Images[0].Image.Position := 0;
    Parsed.Images[0].Image.ReadBuffer(ReadBackBytes[1], Length(ReadBackBytes));
    AssertEquals(DummyPng, ReadBackBytes);
  finally
    Parsed.Free;
    TagStream.Free;
    CompPayload.Free;
    RawPayload.Free;
  end;
end;

procedure TMp3Testv24.TestEmbeddedNulExtraction;
const
  Utf16LeBuf: array[0..13] of byte = (
    $FF, $FE, Ord('A'), 0, Ord('B'), 0, 0, 0, Ord('C'), 0, Ord('D'), 0, 0, 0
  );
  Utf16BeBuf: array[0..11] of byte = (
    0, Ord('X'), 0, Ord('Y'), 0, 0, 0, Ord('Z'), 0, 0, 0, Ord('!')
  );
  Utf16BomOnly: array[0..3] of byte = (
    $FF, $FE, 0, 0
  );
  Utf8Buf: array[0..6] of byte = (
    Ord('F'), Ord('o'), Ord('o'), 0, Ord('B'), Ord('a'), Ord('r')
  );
  AnsiBuf: array[0..6] of byte = (
    Ord('H'), Ord('i'), 0, Ord('E'), Ord('x'), Ord('t'), 0
  );
begin
  AssertEquals('AB', ExtractString(1, @Utf16LeBuf[0], SizeOf(Utf16LeBuf)));
  AssertEquals('XY', ExtractString(2, @Utf16BeBuf[0], SizeOf(Utf16BeBuf)));
  AssertEquals('', ExtractString(1, @Utf16BomOnly[0], SizeOf(Utf16BomOnly)));
  AssertEquals('Foo', ExtractString(3, @Utf8Buf[0], SizeOf(Utf8Buf)));
  AssertEquals('Hi', ExtractString(0, @AnsiBuf[0], SizeOf(AnsiBuf)));
end;

initialization
  RegisterTestDecorator(TMP3TestSetupv24, TMp3Testv24);
end.
