unit testMp4;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testutils, testregistry, testdecorator, testreader, basetag, file_Mp4, tag_MP4;

type


  TMp4TestSetup = class(TReaderTestSetup)
  protected
    function GetFileName: string; override;
    function GetClass: TTagReaderClass; override;
  end;

  TMp4Test = class(TReaderTest)
  protected
    function CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean; override;
  published
    procedure TestSaveAndRoundtrip;
    procedure TestFastStartChunkOffsetShift;
    procedure TestForTagReadingMatchesFullScan;
  end;


implementation

function TMp4TestSetup.GetFileName: string;
begin
  Result := TEST_PATH+'sample-m4a.m4a';
end;

function TMp4TestSetup.GetClass: TTagReaderClass;
begin
  Result := TMp4Reader;
end;

function TMp4Test.CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean;
begin
  UnusedKey := #169 + 'too';
  UnusedVal := 'OvoTag Unused Encoder Tool';
  ATags.SetFrameValue(UnusedKey, UnusedVal, TMp4Frame);
  Result := True;
end;

procedure TMp4Test.TestSaveAndRoundtrip;
var
  Writer, Reloaded: TMp4Reader;
  TempFile: string;
  Updated, ReadBack: TCommonTags;
  OriginalFrames, ReloadedFrames, i, FreeformCount: integer;
begin
  TempFile := GetTempFileName('', 'ovotag_mp4_test_') + '.m4a';
  Writer := TMp4Reader.Create(TEST_PATH + 'sample-m4a.m4a');
  Reloaded := nil;
  try
    AssertTrue(Writer.isUpdateable);
    OriginalFrames := Writer.Tags.Count;
    Updated := Writer.GetCommonTags;
    Updated.Title := 'Updated ° Title';
    Updated.Artist := 'New Artist à';
    Updated.Album := 'New Album è';
    Updated.AlbumArtist := 'Various Artists';
    Updated.Year := '2026';
    Updated.Genre := 'Jazz';
    Updated.Comment := 'Saved via TMp4Reader';
    Updated.Track := 7;
    Updated.TrackString := '7/12';

    Writer.SetCommonTags(Updated);
    AssertTrue(Writer.SaveToFile(TempFile));

    Reloaded := TMp4Reader.Create(TempFile);
    ReadBack := Reloaded.GetCommonTags;
    AssertEquals('Updated ° Title', ReadBack.Title);
    AssertEquals('New Artist à', ReadBack.Artist);
    AssertEquals('New Album è', ReadBack.Album);
    AssertEquals('Various Artists', ReadBack.AlbumArtist);
    AssertEquals('2026', ReadBack.Year);
    AssertEquals('Jazz', ReadBack.Genre);
    AssertEquals('Saved via TMp4Reader', ReadBack.Comment);
    AssertEquals(7, ReadBack.Track);
    AssertTrue(ReadBack.HasImage);
    AssertEquals(Writer.Duration, Reloaded.Duration);

    FreeformCount := 0;
    for i := 0 to Reloaded.Tags.Count - 1 do
      if Reloaded.Tags.Frames[i].ID = '----' then
        Inc(FreeformCount);
    AssertTrue(FreeformCount > 0);
    ReloadedFrames := Reloaded.Tags.Count;
    AssertTrue(ReloadedFrames >= OriginalFrames);

    // Also verify UpdateFile in-place on TempFile
    ReadBack.Title := 'In-Place Updated';
    Reloaded.SetCommonTags(ReadBack);
    AssertTrue(Reloaded.UpdateFile);
    FreeAndNil(Reloaded);

    Reloaded := TMp4Reader.Create(TempFile);
    AssertEquals('In-Place Updated', Reloaded.GetCommonTags.Title);
    AssertTrue(Reloaded.GetCommonTags.HasImage);
  finally
    Reloaded.Free;
    Writer.Free;
    if FileExists(TempFile) then
      DeleteFile(TempFile);
  end;
end;

procedure TMp4Test.TestFastStartChunkOffsetShift;
var
  SrcStream, DstStream: TMemoryStream;
  AtomList: TMP4AtomList;
  FtypAtom, MoovAtom, MdatAtom, StcoAtom: TMp4Atom;
  FastStartFile, UpdatedFile: string;
  BeforeStco, AfterStco, OldMoovEnd, Delta: DWord;
  Reader: TMp4Reader;
  CT: TCommonTags;
  NewAtoms: TMP4AtomList;
  NewMoov: TMp4Atom;

  function ReadFirstStco(S: TStream; List: TMP4AtomList): DWord;
  var
    M, T, Stco: TMp4Atom;
  begin
    Result := 0;
    M := List.Find('moov', EmptyAtom, EmptyAtom, EmptyAtom);
    if not Assigned(M) then Exit;
    T := M.Find('trak', EmptyAtom, EmptyAtom, EmptyAtom);
    if not Assigned(T) then Exit;
    Stco := T.Find('mdia', 'minf', 'stbl', 'stco');
    if not Assigned(Stco) then Exit;
    S.Seek(Stco.Offset + 16, soFromBeginning);
    Result := BEtoN(S.ReadDWord);
  end;

begin
  FastStartFile := GetTempFileName('', 'ovotag_faststart_') + '.m4a';
  UpdatedFile := GetTempFileName('', 'ovotag_faststart_out_') + '.m4a';
  SrcStream := TMemoryStream.Create;
  DstStream := TMemoryStream.Create;
  AtomList := nil;
  NewAtoms := nil;
  Reader := nil;
  try
    SrcStream.LoadFromFile(TEST_PATH + 'sample-m4a.m4a');
    AtomList := TMP4AtomList.Create(SrcStream);
    FtypAtom := AtomList.Find('ftyp', EmptyAtom, EmptyAtom, EmptyAtom);
    MoovAtom := AtomList.Find('moov', EmptyAtom, EmptyAtom, EmptyAtom);
    MdatAtom := AtomList.Find('mdat', EmptyAtom, EmptyAtom, EmptyAtom);
    AssertTrue(Assigned(FtypAtom) and Assigned(MoovAtom) and Assigned(MdatAtom));

    // Write ftyp + moov + mdat (fast-start layout where moov precedes mdat)
    SrcStream.Seek(FtypAtom.Offset, soFromBeginning);
    DstStream.CopyFrom(SrcStream, FtypAtom.AtomLength);
    SrcStream.Seek(MoovAtom.Offset, soFromBeginning);
    DstStream.CopyFrom(SrcStream, MoovAtom.AtomLength);
    SrcStream.Seek(MdatAtom.Offset, soFromBeginning);
    DstStream.CopyFrom(SrcStream, MdatAtom.AtomLength);

    // Patch stco in DstStream to match new mdat offset
    DstStream.Position := 0;
    NewAtoms := TMP4AtomList.Create(DstStream);
    NewMoov := NewAtoms.Find('moov', EmptyAtom, EmptyAtom, EmptyAtom);
    StcoAtom := NewMoov.Find('trak', 'mdia', 'minf', 'stbl');
    AssertTrue(Assigned(StcoAtom));
    OldMoovEnd := FtypAtom.AtomLength + MoovAtom.AtomLength;
    // Shift stco relative to mdat position: new mdat = OldMoovEnd, old mdat = MdatAtom.Offset
    BeforeStco := ReadFirstStco(DstStream, NewAtoms);
    Delta := DWord(OldMoovEnd + (BeforeStco - MdatAtom.Offset));
    StcoAtom := StcoAtom.Find('stco', EmptyAtom, EmptyAtom, EmptyAtom);
    AssertTrue(Assigned(StcoAtom));
    DstStream.Seek(StcoAtom.Offset + 16, soFromBeginning);
    DstStream.WriteDWord(NtoBE(Delta));
    FreeAndNil(NewAtoms);

    DstStream.SaveToFile(FastStartFile);

    // Now edit with TMp4Reader and make tags much larger so moov grows past free padding
    Reader := TMp4Reader.Create(FastStartFile);
    CT := Reader.GetCommonTags;
    CT.Comment := StringOfChar('X', 2048);
    Reader.SetCommonTags(CT);
    AssertTrue(Reader.SaveToFile(UpdatedFile));

    SrcStream.Clear;
    SrcStream.LoadFromFile(UpdatedFile);
    NewAtoms := TMP4AtomList.Create(SrcStream);
    NewMoov := NewAtoms.Find('moov', EmptyAtom, EmptyAtom, EmptyAtom);
    AssertTrue(Assigned(NewMoov));
    AssertTrue(NewMoov.AtomLength > MoovAtom.AtomLength);
    AfterStco := ReadFirstStco(SrcStream, NewAtoms);
    AssertEquals(Int64(Delta + (NewMoov.AtomLength - MoovAtom.AtomLength)), Int64(AfterStco));
  finally
    Reader.Free;
    NewAtoms.Free;
    AtomList.Free;
    DstStream.Free;
    SrcStream.Free;
    if FileExists(FastStartFile) then DeleteFile(FastStartFile);
    if FileExists(UpdatedFile) then DeleteFile(UpdatedFile);
  end;
end;

procedure TMp4Test.TestForTagReadingMatchesFullScan;
var
  FS: TFileStream;
  FullAtoms: TMP4AtomList;
  FullIlst: TMp4Atom;
  FullTags: TMp4Tags;
  i: integer;
begin
  FS := TFileStream.Create(TEST_PATH + 'sample-m4a.m4a', fmOpenRead or fmShareDenyNone);
  FullAtoms := nil;
  FullTags := nil;
  try
    FullAtoms := TMP4AtomList.Create(FS, False);
    FullIlst := FullAtoms.Find('moov', 'udta', 'meta', 'ilst');
    AssertTrue(Assigned(FullIlst));
    FullTags := TMp4Tags.Create;
    FullTags.SourceFileName := TEST_PATH + 'sample-m4a.m4a';
    AssertTrue(FullTags.ReadFromStream(FS, FullIlst));

    AssertEquals(FullTags.Count, Tags.Tags.Count);
    AssertEquals(FullTags.ImageCount, Tags.Tags.ImageCount);
    for i := 0 to FullTags.Count - 1 do
    begin
      AssertEquals(FullTags.Frames[i].ID, Tags.Tags.Frames[i].ID);
      AssertEquals(FullTags.Frames[i].AsString, Tags.Tags.Frames[i].AsString);
    end;
  finally
    FullTags.Free;
    FullAtoms.Free;
    FS.Free;
  end;
end;

initialization
  RegisterTestDecorator(TMp4TestSetup, TMp4Test);
end.
