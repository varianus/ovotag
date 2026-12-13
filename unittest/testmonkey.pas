unit testMonkey;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testutils, testregistry, testdecorator, testreader, basetag, file_Monkey, tag_id3v2, tag_APE, CommonFunctions;

type


  TMonkeyTestSetup = class(TReaderTestSetup)
  protected
    function GetFileName: string; override;
    function GetClass: TTagReaderClass; override;
  end;

  TMonkeyTest = class(TReaderTest)
  protected
    function CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean; override;
  published
    procedure TestId3v2TaggedMonkeySave;
  end;


implementation

function TMonkeyTestSetup.GetFileName: string;
begin
  Result := TEST_PATH+'sample-ape.ape';
end;

function TMonkeyTestSetup.GetClass: TTagReaderClass;
begin
  Result := TMonkeyReader;
end;

{ TMonkeyTest }

function TMonkeyTest.CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean;
begin
  UnusedKey := 'CUSTOM_UNUSED_TAG';
  UnusedVal := 'KeepMeApe123';
  ATags.SetFrameValue(UnusedKey, UnusedVal, TAPEFrame);
  Result := True;
end;

procedure TMonkeyTest.TestId3v2TaggedMonkeySave;
var
  WorkCopy, OutCopy: string;
  FS: TFileStream;
  ID3: TID3Tags;
  Common: TCommonTags;
  MacHdr: array[0..7] of byte;
  Reader, Reloaded: TMonkeyReader;
  Header: TID3Header;
  TagEndPos: int64;
  MacMarker: array[1..4] of ansichar;
begin
  WorkCopy := GetTempFileName('', 'ovotag_ape_id3_') + '.ape';
  OutCopy := GetTempFileName('', 'ovotag_ape_id3_out_') + '.ape';
  Reader := nil;
  Reloaded := nil;
  ID3 := nil;
  try
    ID3 := TID3Tags.Create;
    ID3.Version := 4;
    Common := Default(TCommonTags);
    Common.Title := 'ID3 Inside APE';
    Common.Artist := 'APE Artist';
    ID3.SetCommonTags(Common);

    FillByte(MacHdr[0], SizeOf(MacHdr), 0);
    MacHdr[0] := Ord('M');
    MacHdr[1] := Ord('A');
    MacHdr[2] := Ord('C');
    MacHdr[3] := Ord(' ');

    FS := TFileStream.Create(WorkCopy, fmCreate or fmOpenReadWrite or fmShareDenyNone);
    try
      ID3.WriteToStream(FS);
      FS.WriteBuffer(MacHdr[0], SizeOf(MacHdr));
    finally
      FS.Free;
    end;
    FreeAndNil(ID3);

    Reader := TMonkeyReader.Create(WorkCopy);
    AssertTrue(Reader.Tags is TID3Tags);
    Common := Reader.GetCommonTags;
    Common.Title := 'Updated ID3 Inside APE';
    Reader.SetCommonTags(Common);
    AssertTrue(Reader.SaveToFile(OutCopy));
    FreeAndNil(Reader);

    Reloaded := TMonkeyReader.Create(OutCopy);
    AssertTrue(Reloaded.Tags is TID3Tags);
    AssertEquals('Updated ID3 Inside APE', Reloaded.GetCommonTags.Title);
    AssertEquals('APE Artist', Reloaded.GetCommonTags.Artist);
    FreeAndNil(Reloaded);

    // Verify rewritten ID3v2 header lands directly on 'MAC ' without duplicate headers
    FS := TFileStream.Create(OutCopy, fmOpenRead or fmShareDenyNone);
    try
      FS.ReadBuffer(Header, SizeOf(Header));
      AssertEquals(ID3_HEADER_MARKER, Header.Marker);
      TagEndPos := SizeOf(Header) + SyncSafe_Decode(Header.size);
      FS.Seek(TagEndPos, soFromBeginning);
      FS.ReadBuffer(MacMarker[1], 4);
      AssertEquals('MAC ', string(MacMarker));
    finally
      FS.Free;
    end;
  finally
    ID3.Free;
    Reloaded.Free;
    Reader.Free;
    if FileExists(WorkCopy) then DeleteFile(WorkCopy);
    if FileExists(OutCopy) then DeleteFile(OutCopy);
  end;
end;

initialization
  RegisterTestDecorator(TMonkeyTestSetup, TMonkeyTest);
end.
