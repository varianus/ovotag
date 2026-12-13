unit testflac;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testutils, testregistry, testdecorator, testreader, basetag, file_flac, tag_Vorbis;

type

  { TMP3TestSetup }

  TFlacTestSetup = class(TReaderTestSetup)
  protected
    function GetFileName: string; override;
    function GetClass: TTagReaderClass; override;
  end;

  TFlacTest = class(TReaderTest)
  protected
    function CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean; override;
  published
    procedure TestUntaggedFlacSaveAndReload;
  end;


implementation

function TFlacTestSetup.GetFileName: string;
begin
  Result := TEST_PATH+'sample-flac.flac';
end;

function TFlacTestSetup.GetClass: TTagReaderClass;
begin
  Result := TFlacReader;
end;

{ TFlacTest }

function TFlacTest.CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean;
begin
  UnusedKey := 'CUSTOM_UNUSED_TAG';
  UnusedVal := 'KeepMeFlac123';
  ATags.SetFrameValue(UnusedKey, UnusedVal, TVorbisFrame);
  Result := True;
end;

procedure TFlacTest.TestUntaggedFlacSaveAndReload;
const
  DummyAudio: array[0..7] of byte = ($FF, $F8, $C9, $18, $00, $AA, $55, $42);
var
  WorkCopy, OutCopy: string;
  FS: TFileStream;
  Header: array[0..41] of byte;
  Reader, Reloaded: TFlacReader;
  Edited, ReadBack: TCommonTags;
  TailBuf: array[0..7] of byte;
  i: integer;
begin
  WorkCopy := GetTempFileName('', 'ovotag_untagged_') + '.flac';
  OutCopy := GetTempFileName('', 'ovotag_untagged_out_') + '.flac';
  Reader := nil;
  Reloaded := nil;
  try
    FillByte(Header[0], SizeOf(Header), 0);
    // 'fLaC'
    Header[0] := Ord('f');
    Header[1] := Ord('L');
    Header[2] := Ord('a');
    Header[3] := Ord('C');
    // STREAMINFO block header: last-metadata-block flag ($80) | type 0, length = 34 ($000022)
    Header[4] := $80;
    Header[5] := $00;
    Header[6] := $00;
    Header[7] := $22;
    // STREAMINFO sample rate = 44100 ($0AC44), channels = 2 (1 stored), bps = 16 (15 stored), total samples = 176400 ($02B110)
    // Bytes 10..17 of STREAMINFO = Header[18..25]:
    // 20-bit SR ($0AC44) + 3-bit (channels-1=1) + 5-bit (bps-1=15) + 36-bit samples (176400)
    Header[18] := $0A;
    Header[19] := $C4;
    Header[20] := $42; // low nibble 4 + (1 shl 1) = $42? Let's encode cleanly:
    // Byte 18: SR bits 19..12 = $0A
    // Byte 19: SR bits 11..4  = $C4
    // Byte 20: SR bits 3..0 (4) | (ch-1=1 shl 1) (2) | bps bit 4 (0) = $42
    // Byte 21: bps bits 3..0 (15=$F shl 4 = $F0) | samples bits 35..32 (0) = $F0
    // Bytes 22..25: samples bits 31..0 = 176400 = $0002B110
    Header[21] := $F0;
    Header[22] := $00;
    Header[23] := $02;
    Header[24] := $B1;
    Header[25] := $10;

    FS := TFileStream.Create(WorkCopy, fmCreate or fmOpenReadWrite or fmShareDenyNone);
    try
      FS.WriteBuffer(Header[0], SizeOf(Header));
      FS.WriteBuffer(DummyAudio[0], SizeOf(DummyAudio));
    finally
      FS.Free;
    end;

    Reader := TFlacReader.Create(WorkCopy);
    AssertTrue(Reader.isUpdateable);
    AssertEquals(4, trunc(Reader.Duration / 1000));

    Edited := Reader.GetCommonTags;
    Edited.Title := 'Newly Tagged FLAC';
    Edited.Artist := 'Test Artist';
    Edited.Album := 'Test Album';
    Reader.SetCommonTags(Edited);
    AssertTrue(Reader.SaveToFile(OutCopy));
    FreeAndNil(Reader);

    Reloaded := TFlacReader.Create(OutCopy);
    ReadBack := Reloaded.GetCommonTags;
    AssertEquals('Newly Tagged FLAC', ReadBack.Title);
    AssertEquals('Test Artist', ReadBack.Artist);
    AssertEquals('Test Album', ReadBack.Album);
    AssertEquals(4, trunc(Reloaded.Duration / 1000));
    FreeAndNil(Reloaded);

    // Verify trailing dummy audio bytes were preserved untouched
    FS := TFileStream.Create(OutCopy, fmOpenRead or fmShareDenyNone);
    try
      AssertTrue(FS.Size > SizeOf(DummyAudio));
      FS.Seek(FS.Size - SizeOf(DummyAudio), soFromBeginning);
      FS.ReadBuffer(TailBuf[0], SizeOf(DummyAudio));
      for i := 0 to High(DummyAudio) do
        AssertEquals(DummyAudio[i], TailBuf[i]);
    finally
      FS.Free;
    end;
  finally
    Reloaded.Free;
    Reader.Free;
    if FileExists(WorkCopy) then DeleteFile(WorkCopy);
    if FileExists(OutCopy) then DeleteFile(OutCopy);
  end;
end;

initialization
  RegisterTestDecorator(TFlacTestSetup, TFlacTest);
end.
